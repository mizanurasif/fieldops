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
