export enum TaskStatus {
  PENDING = 'PENDING',
  IN_PROGRESS = 'IN_PROGRESS',
  COMPLETED = 'COMPLETED',
  CANCELLED = 'CANCELLED',
}

/** The tasks still to do. A task is overdue when it is active and past its dueAt. */
export const ACTIVE_STATUSES = [TaskStatus.PENDING, TaskStatus.IN_PROGRESS];

export enum Priority {
  LOW = 'LOW',
  MEDIUM = 'MEDIUM',
  HIGH = 'HIGH',
  URGENT = 'URGENT',
}

/** One row of the Task table. All ids are UUIDs and all dates are UTC. */
export class Task {
  id: string;
  title: string;
  description: string | null;
  status: TaskStatus;
  priority: Priority;
  dueAt: Date;

  /** Human-readable place, e.g. "Pump station 3". */
  locationName: string | null;
  /** Latitude in decimal degrees (WGS 84), -90..90. Optional. */
  lat: number | null;
  /** Longitude in decimal degrees (WGS 84), -180..180. Optional. */
  lng: number | null;

  /**
   * The employee (User id) doing the task.
   * @see User
   */
  assigneeId: string;
  /**
   * The manager (User id) who created the task.
   * @see User
   */
  createdById: string;

  /** Set when status becomes COMPLETED. */
  completedAt: Date | null;

  /**
   * Server-only. The deadline cron job sets these when it sends the
   * "due in 24 h" / "due in 1 h" reminders, so each is sent only once.
   * Reset both to null when dueAt changes. Never sent to the app.
   */
  reminded24hAt: Date | null;
  reminded1hAt: Date | null;

  createdAt: Date;
  updatedAt: Date;
}

/**
 * One item of GET /tasks (inside `Paginated<TaskListItem>`): the full task
 * without the server-only reminder fields, plus the assignee's name for the
 * task card. The app works out "Overdue" itself from dueAt and status.
 */
export type TaskListItem = Omit<Task, 'reminded24hAt' | 'reminded1hAt'> & {
  assignee: { id: string; name: string };
};
