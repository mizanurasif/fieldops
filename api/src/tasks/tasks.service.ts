import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { InjectDrizzle } from '@nestjs/drizzle';
import { and, asc, count, desc, eq, ilike, inArray, lt, or } from 'drizzle-orm';
import type { AuthUser } from '../auth/current-user.decorator.js';
import {
  escapeLike,
  paginated,
  parseDate,
  parseEnumList,
  parsePage,
  parseSort,
  parseUuid,
  type Paginated,
} from '../common/pagination.js';
import type { Database } from '../db/database.js';
import { taskActivities, tasks, users } from '../db/schema.js';
import { CreateTaskDto } from './dto/create-task.dto.js';
import { UpdateTaskStatusDto } from './dto/update-task-status.dto.js';
import { UpdateTaskDto } from './dto/update-task.dto.js';
import type { TaskActivityItem } from './entities/task-activity.entity.js';
import {
  ACTIVE_STATUSES,
  Priority,
  TaskStatus,
  type TaskListItem,
} from './entities/task.entity.js';
import type { UUID } from 'node:crypto';
import { Role } from '../users/entities/user.entity.js';

/** Query string of GET /tasks. Every value arrives as a string. */
export interface TaskListQuery {
  page?: string;
  limit?: string;
  /** Comma list, e.g. `PENDING,IN_PROGRESS`. */
  status?: string;
  /** Comma list, e.g. `HIGH,URGENT`. */
  priority?: string;
  assigneeId?: string;
  /** ISO 8601, e.g. `2026-12-31T00:00:00Z`. */
  dueBefore?: string;
  /** Case-insensitive match on title and description. */
  search?: string;
  /** `field:asc` or `field:desc`. Default `dueAt:asc`. */
  sort?: string;
}

/** The columns `?sort=` may use. Priority sorts LOW → URGENT (the enum's order). */
const SORT_COLUMNS = {
  dueAt: tasks.dueAt,
  createdAt: tasks.createdAt,
  updatedAt: tasks.updatedAt,
  priority: tasks.priority,
  title: tasks.title,
} as const;
type SortField = keyof typeof SORT_COLUMNS;
const SORT_FIELDS = Object.keys(SORT_COLUMNS) as SortField[];

/**
 * What one item of GET /tasks contains (see TaskListItem). Listed column by
 * column, so a new server-only column is never sent to the app by accident.
 */
export const taskListColumns = {
  id: tasks.id,
  title: tasks.title,
  description: tasks.description,
  status: tasks.status,
  priority: tasks.priority,
  dueAt: tasks.dueAt,
  locationName: tasks.locationName,
  lat: tasks.lat,
  lng: tasks.lng,
  assigneeId: tasks.assigneeId,
  assignee: { id: users.id, name: users.name },
  createdById: tasks.createdById,
  completedAt: tasks.completedAt,
  createdAt: tasks.createdAt,
  updatedAt: tasks.updatedAt,
};

@Injectable()
export class TasksService {
  constructor(@InjectDrizzle() private readonly db: Database) {}

  /** POST /tasks. Answers with the new task in the same shape as GET /tasks/:id. */
  async create(
    createTaskDto: CreateTaskDto,
    user: AuthUser,
  ): Promise<TaskListItem> {
    // Check the assignee first: an unknown id would otherwise be a foreign-key error (500).
    await this.checkAssignee(createTaskDto.assigneeId);

    const [created] = await this.db
      .insert(tasks)
      // Only the field values are wanted here, so dropping the DTO's class is fine.
      // oxlint-disable-next-line typescript/no-misused-spread
      .values({ ...createTaskDto, createdById: user.id })
      .returning({ id: tasks.id });

    // Read it back so the answer has assignee { id, name } and no server-only columns.
    return this.findOne(created.id, user);
  }

  /**
   * GET /tasks with filters, search, sort and pagination. Managers see every
   * task; employees see only their own, whatever `assigneeId` they send.
   */
  async findAll(
    query: TaskListQuery,
    user: AuthUser,
  ): Promise<Paginated<TaskListItem>> {
    // Check the query string first, so bad input is a 400 and not a 500.
    const page = parsePage(query.page, query.limit);
    const status = parseEnumList('status', query.status, TaskStatus);
    const priority = parseEnumList('priority', query.priority, Priority);
    const assigneeFilter = parseUuid('assigneeId', query.assigneeId);
    const assigneeId = user.role === Role.MANAGER ? assigneeFilter : user.id;
    const dueBefore = parseDate('dueBefore', query.dueBefore);
    const sort = parseSort(query.sort, SORT_FIELDS, {
      field: 'dueAt',
      direction: 'asc',
    });
    const search = query.search?.trim();

    // and() skips undefined conditions, so a filter only applies when it was given.
    const where = and(
      status && inArray(tasks.status, status),
      priority && inArray(tasks.priority, priority),
      assigneeId ? eq(tasks.assigneeId, assigneeId) : undefined,
      dueBefore && lt(tasks.dueAt, dueBefore),
      search
        ? or(
            ilike(tasks.title, `%${escapeLike(search)}%`),
            ilike(tasks.description, `%${escapeLike(search)}%`),
          )
        : undefined,
    );

    const orderBy = sort.direction === 'asc' ? asc : desc;

    const [data, [{ total }]] = await Promise.all([
      this.db
        .select(taskListColumns)
        .from(tasks)
        .innerJoin(users, eq(tasks.assigneeId, users.id))
        .where(where)
        // id breaks ties, so a row never shows up on two pages.
        .orderBy(orderBy(SORT_COLUMNS[sort.field]), asc(tasks.id))
        .limit(page.limit)
        .offset(page.offset),
      this.db.select({ total: count() }).from(tasks).where(where),
    ]);

    return paginated(data, total, page);
  }

  /**
   * GET /tasks/:id. The controller's ParseUUIDPipe already rejected bad ids (400).
   * Takes a plain string so create() can pass the id the database returned.
   * An employee may only open a task assigned to them.
   */
  async findOne(id: string, user: AuthUser): Promise<TaskListItem> {
    const [task] = await this.db
      .select(taskListColumns)
      .from(tasks)
      .innerJoin(users, eq(tasks.assigneeId, users.id))
      .where(eq(tasks.id, id))
      .limit(1);

    if (!task) throw new NotFoundException(`Task ${id} not found`);
    if (user.role !== Role.MANAGER && task.assigneeId !== user.id) {
      throw new ForbiddenException('This task is not assigned to you');
    }
    return task;
  }

  /** PATCH /tasks/:id. Only the fields in the body change. */
  async update(
    id: UUID,
    updateTaskDto: UpdateTaskDto,
    user: AuthUser,
  ): Promise<TaskListItem> {
    // Every field is optional, so `{}` passes validation; Drizzle would throw
    // "No values to set" (a 500), so answer 400 instead.
    if (Object.values(updateTaskDto).every((value) => value === undefined)) {
      throw new BadRequestException('Send at least one field to change');
    }
    if (updateTaskDto.assigneeId) {
      await this.checkAssignee(updateTaskDto.assigneeId);
    }

    // A new deadline needs new reminders, so clear the cron's "already sent" marks.
    const reminders =
      updateTaskDto.dueAt === undefined
        ? {}
        : { reminded24hAt: null, reminded1hAt: null };

    const [updated] = await this.db
      .update(tasks)
      // Only the field values are wanted here, so dropping the DTO's class is fine.
      // oxlint-disable-next-line typescript/no-misused-spread
      .set({ ...updateTaskDto, ...reminders })
      .where(eq(tasks.id, id))
      .returning({ id: tasks.id });

    if (!updated) throw new NotFoundException(`Task ${id} not found`);
    return this.findOne(id, user);
  }

  /**
   * DELETE /tasks/:id. A soft delete: the task becomes CANCELLED and keeps its
   * activity history. Answers with the cancelled task.
   */
  async remove(id: UUID, user: AuthUser): Promise<TaskListItem> {
    const [cancelled] = await this.db
      .update(tasks)
      .set({ status: TaskStatus.CANCELLED })
      .where(eq(tasks.id, id))
      .returning({ id: tasks.id });

    if (!cancelled) throw new NotFoundException(`Task ${id} not found`);
    return this.findOne(id, user);
  }

  /**
   * PATCH /tasks/:id/status. Only the assignee may change it. Changes the
   * status and logs a TaskActivity row in one transaction, so the history
   * never misses a change. Sending the current status again is allowed with a
   * note, so one status can have many notes. Answers with the updated task.
   */
  async updateStatus(
    id: UUID,
    dto: UpdateTaskStatusDto,
    user: AuthUser,
  ): Promise<TaskListItem> {
    const task = await this.findOne(id, user);
    if (task.assigneeId !== user.id) {
      throw new ForbiddenException('Only the assignee can change the status');
    }
    if (!ACTIVE_STATUSES.includes(task.status)) {
      throw new BadRequestException(`A ${task.status} task can't change`);
    }
    if (dto.status === TaskStatus.CANCELLED) {
      throw new BadRequestException('Only a manager can cancel a task');
    }
    const note = dto.note?.trim() || null;
    if (dto.status === task.status && !note) {
      throw new BadRequestException('Add a note or choose a different status');
    }

    await this.db.transaction(async (tx) => {
      await tx
        .update(tasks)
        .set({
          status: dto.status,
          completedAt: dto.status === TaskStatus.COMPLETED ? new Date() : null,
        })
        .where(eq(tasks.id, id));

      await tx.insert(taskActivities).values({
        taskId: id,
        userId: user.id,
        fromStatus: task.status,
        toStatus: dto.status,
        note,
        lat: dto.lat ?? null,
        lng: dto.lng ?? null,
      });
    });

    return this.findOne(id, user);
  }

  /**
   * GET /tasks/:id/activity. The task's status history, newest first.
   * findOne() does the 404 and the "not your task" 403.
   */
  async findActivity(id: UUID, user: AuthUser): Promise<TaskActivityItem[]> {
    await this.findOne(id, user);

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
      .where(eq(taskActivities.taskId, id))
      .orderBy(desc(taskActivities.createdAt), asc(taskActivities.id));
  }

  /** 400 unless `id` belongs to an active employee. */
  private async checkAssignee(id: string): Promise<void> {
    const [user] = await this.db
      .select({ role: users.role, isActive: users.isActive })
      .from(users)
      .where(eq(users.id, id))
      .limit(1);

    if (!user || !user.isActive || user.role !== Role.EMPLOYEE) {
      throw new BadRequestException(
        'assigneeId must be the id of an active employee',
      );
    }
  }
}
