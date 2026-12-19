import { Injectable } from '@nestjs/common';
import { InjectDrizzle } from '@nestjs/drizzle';
import {
  and,
  asc,
  count,
  desc,
  eq,
  gte,
  inArray,
  lt,
  or,
  type SQL,
} from 'drizzle-orm';
import type { AuthUser } from '../auth/current-user.decorator.js';
import type { Database } from '../db/database.js';
import { issues, taskActivities, tasks, users } from '../db/schema.js';
import { IssueStatus } from '../issues/entities/issue.entity.js';
import type { TaskActivityItem } from '../tasks/entities/task-activity.entity.js';
import {
  ACTIVE_STATUSES,
  Priority,
  TaskStatus,
  type TaskListItem,
} from '../tasks/entities/task.entity.js';
import { taskListColumns } from '../tasks/tasks.service.js';
import { DAY_MS, dayRange, parseUtcOffset } from './day-range.js';
import type {
  EmployeeDashboard,
  ManagerDashboard,
} from './entities/dashboard.entity.js';

const NEEDS_ATTENTION_LIMIT = 5;
const NEXT_DEADLINES_LIMIT = 3;
const RECENT_ACTIVITY_LIMIT = 10;

const isActive = inArray(tasks.status, ACTIVE_STATUSES);

const isOverdue = (now: Date) => and(isActive, lt(tasks.dueAt, now));

const isCompletedLast7Days = (now: Date) =>
  and(
    eq(tasks.status, TaskStatus.COMPLETED),
    gte(tasks.completedAt, new Date(now.getTime() - 7 * DAY_MS)),
  );

@Injectable()
export class DashboardService {
  constructor(@InjectDrizzle() private readonly db: Database) {}

  /** GET /dashboard/manager: numbers over every task and issue. */
  async manager(): Promise<ManagerDashboard> {
    const now = new Date();

    // The queries don't depend on each other, so they run at the same time.
    const [
      statusCounts,
      priorityCounts,
      overdueCount,
      completedLast7Days,
      openIssueCount,
      needsAttention,
      recentActivity,
    ] = await Promise.all([
      this.countByStatus(),
      this.countByPriority(),
      this.db.$count(tasks, isOverdue(now)),
      this.db.$count(tasks, isCompletedLast7Days(now)),
      this.db.$count(issues, eq(issues.status, IssueStatus.OPEN)),
      this.earliestTasks(
        and(
          isActive,
          or(eq(tasks.priority, Priority.URGENT), lt(tasks.dueAt, now)),
        ),
        NEEDS_ATTENTION_LIMIT,
      ),
      this.recentActivity(),
    ]);

    return {
      statusCounts,
      priorityCounts,
      overdueCount,
      completedLast7Days,
      openIssueCount,
      needsAttention,
      recentActivity,
    };
  }

  /** GET /dashboard/employee: the same idea, over the user's own tasks only. */
  async employee(
    user: AuthUser,
    rawUtcOffset?: string,
  ): Promise<EmployeeDashboard> {
    const now = new Date();
    const today = dayRange(now, parseUtcOffset(rawUtcOffset));
    const isMine = eq(tasks.assigneeId, user.id);

    const [
      statusCounts,
      overdueCount,
      completedLast7Days,
      dueTodayCount,
      nextDeadlines,
      recentActivity,
    ] = await Promise.all([
      this.countByStatus(isMine),
      this.db.$count(tasks, and(isMine, isOverdue(now))),
      this.db.$count(tasks, and(isMine, isCompletedLast7Days(now))),
      this.db.$count(
        tasks,
        and(
          isMine,
          isActive,
          gte(tasks.dueAt, today.start),
          lt(tasks.dueAt, today.end),
        ),
      ),
      this.earliestTasks(
        and(isMine, isActive, gte(tasks.dueAt, now)),
        NEXT_DEADLINES_LIMIT,
      ),
      this.recentActivity(isMine),
    ]);

    return {
      statusCounts,
      overdueCount,
      completedLast7Days,
      dueTodayCount,
      nextDeadlines,
      recentActivity,
    };
  }

  private async countByStatus(
    where?: SQL,
  ): Promise<Record<TaskStatus, number>> {
    const rows = await this.db
      .select({ status: tasks.status, count: count() })
      .from(tasks)
      .where(where)
      .groupBy(tasks.status);

    // The query only returns statuses that have tasks, so start from zero.
    const counts: Record<TaskStatus, number> = {
      [TaskStatus.PENDING]: 0,
      [TaskStatus.IN_PROGRESS]: 0,
      [TaskStatus.COMPLETED]: 0,
      [TaskStatus.CANCELLED]: 0,
    };
    for (const row of rows) counts[row.status] = row.count;
    return counts;
  }

  private async countByPriority(): Promise<Record<Priority, number>> {
    const rows = await this.db
      .select({ priority: tasks.priority, count: count() })
      .from(tasks)
      .groupBy(tasks.priority);

    const counts: Record<Priority, number> = {
      [Priority.LOW]: 0,
      [Priority.MEDIUM]: 0,
      [Priority.HIGH]: 0,
      [Priority.URGENT]: 0,
    };
    for (const row of rows) counts[row.priority] = row.count;
    return counts;
  }

  /** The matching tasks with the earliest deadlines, shaped like GET /tasks. */
  private async earliestTasks(
    where: SQL | undefined,
    limit: number,
  ): Promise<TaskListItem[]> {
    return this.db
      .select(taskListColumns)
      .from(tasks)
      .innerJoin(users, eq(tasks.assigneeId, users.id))
      .where(where)
      .orderBy(asc(tasks.dueAt), asc(tasks.id))
      .limit(limit);
  }

  /** The latest status changes. `where` filters on the task, not on who made the change. */
  private async recentActivity(where?: SQL): Promise<TaskActivityItem[]> {
    return this.db
      .select({
        id: taskActivities.id,
        taskId: taskActivities.taskId,
        userId: taskActivities.userId,
        fromStatus: taskActivities.fromStatus,
        toStatus: taskActivities.toStatus,
        note: taskActivities.note,
        lat: taskActivities.lat,
        lng: taskActivities.lng,
        createdAt: taskActivities.createdAt,
        user: { id: users.id, name: users.name },
        task: { id: tasks.id, title: tasks.title },
      })
      .from(taskActivities)
      .innerJoin(users, eq(taskActivities.userId, users.id))
      .innerJoin(tasks, eq(taskActivities.taskId, tasks.id))
      .where(where)
      .orderBy(desc(taskActivities.createdAt), asc(taskActivities.id))
      .limit(RECENT_ACTIVITY_LIMIT);
  }
}
