import type { TaskActivityItem } from '../../tasks/entities/task-activity.entity.js';
import type {
  Priority,
  TaskListItem,
  TaskStatus,
} from '../../tasks/entities/task.entity.js';

/** The answer of GET /dashboard/manager. Covers every task. */
export interface ManagerDashboard {
  /** Every status is present, with 0 when it has no tasks. */
  statusCounts: Record<TaskStatus, number>;
  /** Every priority is present. Counts all tasks, whatever their status. */
  priorityCounts: Record<Priority, number>;
  /** Not finished and past the deadline. */
  overdueCount: number;
  /** Completed in the last 7 × 24 hours. */
  completedLast7Days: number;
  /** Issues nobody has acknowledged yet. */
  openIssueCount: number;
  /** Up to 5 unfinished tasks that are urgent or overdue, earliest deadline first. */
  needsAttention: TaskListItem[];
  /** The 10 latest status changes. */
  recentActivity: TaskActivityItem[];
}

/** The answer of GET /dashboard/employee. Covers only the user's own tasks. */
export interface EmployeeDashboard {
  statusCounts: Record<TaskStatus, number>;
  overdueCount: number;
  completedLast7Days: number;
  /** Unfinished tasks whose deadline is today, in the user's own time zone. */
  dueTodayCount: number;
  /** The next 3 unfinished tasks. Overdue ones are not here, see overdueCount. */
  nextDeadlines: TaskListItem[];
  /** The 10 latest status changes on the user's tasks. */
  recentActivity: TaskActivityItem[];
}
