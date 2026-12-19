import { TaskStatus } from './task.entity.js';

/**
 * One entry in a task's history. A new row is added for every status change
 * and rows are never edited, so there is no updatedAt.
 * Feeds the task timeline, the "recent activity" lists and the check-in location.
 */
export class TaskActivity {
  id: string;
  /** The Task this entry belongs to. */
  taskId: string;
  /** The User who made the change. */
  userId: string;

  /** Null for the first entry, when the task is created. */
  fromStatus: TaskStatus | null;
  toStatus: TaskStatus;
  /** Optional note, e.g. what was done on completion. */
  note: string | null;

  /** Where the user was (GPS) when they made the change. Not the task's own location. */
  lat: number | null;
  lng: number | null;

  createdAt: Date;
}

/** One line of a "recent activity" list: who changed which task. */
export type TaskActivityItem = TaskActivity & {
  user: { id: string; name: string };
  task: { id: string; title: string };
};
