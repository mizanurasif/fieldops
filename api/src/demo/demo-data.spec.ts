import { IssueStatus } from '../issues/entities/issue.entity.js';
import { TaskStatus } from '../tasks/entities/task.entity.js';
import { Role } from '../users/entities/user.entity.js';
import { demoIssues } from './demo-issues.js';
import { demoTaskActivities, demoTasks } from './demo-tasks.js';
import { demoUsers } from './demo-users.js';

const usersById = new Map(demoUsers.map((u) => [u.id, u]));
const tasksById = new Map(demoTasks.map((t) => [t.id, t]));
const taskIds = new Set(demoTasks.map((t) => t.id));

function historyOf(taskId: string) {
  return demoTaskActivities
    .filter((a) => a.taskId === taskId)
    .sort((a, b) => a.createdAt.getTime() - b.createdAt.getTime());
}

describe('demo data', () => {
  it('has unique ids', () => {
    const ids = [
      ...demoUsers,
      ...demoTasks,
      ...demoTaskActivities,
      ...demoIssues,
    ].map((x) => x.id);
    expect(new Set(ids).size).toBe(ids.length);
  });

  it('assigns every task to an employee and has it created by a manager', () => {
    for (const task of demoTasks) {
      expect(usersById.get(task.assigneeId)?.role).toBe(Role.EMPLOYEE);
      expect(usersById.get(task.createdById)?.role).toBe(Role.MANAGER);
    }
  });

  it('links every activity to an existing task and user', () => {
    for (const activity of demoTaskActivities) {
      expect(taskIds.has(activity.taskId)).toBe(true);
      expect(usersById.has(activity.userId)).toBe(true);
    }
  });

  it.each(demoTasks.map((t) => [t.title, t] as const))(
    '"%s" has a history that ends in its current status',
    (_title, task) => {
      const history = historyOf(task.id);

      // Starts with the "created" entry.
      expect(history[0].fromStatus).toBeNull();
      expect(history[0].toStatus).toBe(TaskStatus.PENDING);

      // Each entry continues from the previous one.
      for (let i = 1; i < history.length; i++) {
        expect(history[i].fromStatus).toBe(history[i - 1].toStatus);
      }

      const last = history[history.length - 1];
      expect(last.toStatus).toBe(task.status);

      // completedAt is set only for COMPLETED tasks, at the completing entry.
      if (task.status === TaskStatus.COMPLETED) {
        expect(task.completedAt).toEqual(last.createdAt);
      } else {
        expect(task.completedAt).toBeNull();
      }
    },
  );
});

describe('demo issues', () => {
  it.each(demoIssues.map((i) => [i.title, i] as const))(
    '"%s" follows the issue rules',
    (_title, issue) => {
      // Reported by an employee, with a description of at least 10 characters.
      expect(usersById.get(issue.reportedById)?.role).toBe(Role.EMPLOYEE);
      expect(issue.description.length).toBeGreaterThanOrEqual(10);

      // Assigned to a real user, once a manager has looked at it.
      expect(issue.assigneeId === null).toBe(issue.status === IssueStatus.OPEN);
      if (issue.assigneeId !== null) {
        expect(usersById.has(issue.assigneeId)).toBe(true);
      }

      // Coordinates come as a pair: both set or both null.
      expect(issue.lat === null).toBe(issue.lng === null);

      // A linked task exists, belongs to the reporter and existed first.
      if (issue.taskId !== null) {
        const task = tasksById.get(issue.taskId);
        expect(task?.assigneeId).toBe(issue.reportedById);
        expect(issue.createdAt.getTime()).toBeGreaterThan(
          task!.createdAt.getTime(),
        );
      }

      // resolvedById and resolvedAt are set only for RESOLVED issues, by a manager.
      if (issue.status === IssueStatus.RESOLVED) {
        expect(usersById.get(issue.resolvedById!)?.role).toBe(Role.MANAGER);
        expect(issue.resolvedAt).toEqual(issue.updatedAt);
      } else {
        expect(issue.resolvedById).toBeNull();
        expect(issue.resolvedAt).toBeNull();
      }

      expect(issue.updatedAt.getTime()).toBeGreaterThanOrEqual(
        issue.createdAt.getTime(),
      );
    },
  );
});
