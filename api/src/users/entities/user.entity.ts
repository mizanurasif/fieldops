import type { TaskStatus } from '../../tasks/entities/task.entity.js';

export enum Role {
  MANAGER = 'MANAGER',
  EMPLOYEE = 'EMPLOYEE',
}

/** One row of the User table. All ids are UUIDs and all dates are UTC. */
export class User {
  id: string;
  name: string;
  /** Unique. Used to log in. */
  email: string;
  /** Server-only. A bcrypt hash, never the raw password. Never returned by the API. */
  passwordHash: string;
  role: Role;
  phone: string | null;
  avatarUrl: string | null;

  /** Last known GPS position (decimal degrees), shown on the manager's team map. */
  lastLat: number | null;
  lastLng: number | null;
  lastSeenAt: Date | null;

  /** False when the account is deactivated; inactive users cannot log in. */
  isActive: boolean;

  createdAt: Date;
  updatedAt: Date;
}

/** A user as the API returns it. Never contains passwordHash. */
export type PublicUser = Omit<User, 'passwordHash' | 'createdAt' | 'updatedAt'>;

/**
 * One item of GET /users (inside `Paginated<UserListItem>`): an employee for
 * the manager's team list and map.
 */
export type UserListItem = PublicUser & {
  /** How many of their tasks are PENDING or IN_PROGRESS. */
  activeTaskCount: number;
};

/** What GET /users/:id answers with: the list item plus a task count per status. */
export type UserProfile = UserListItem & {
  taskCounts: Record<TaskStatus, number>;
};
