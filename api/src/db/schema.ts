/**
 * FieldOps database schema (Drizzle). Tables and enums follow the plan's
 * "Data model and API" section. All ids are UUIDs and all dates are UTC.
 *
 * Column names: write keys in camelCase here. `casing: 'snake_case'` (set in
 * database.ts and drizzle.config.ts) stores them as snake_case in Postgres,
 * e.g. `passwordHash` → `password_hash`.
 *
 * Still to add: device_tokens, notifications.
 */
import {
  boolean,
  doublePrecision,
  index,
  integer,
  pgEnum,
  pgTable,
  text,
  timestamp,
  uuid,
} from 'drizzle-orm/pg-core';
import {
  IssueCategory,
  IssueSeverity,
  IssueStatus,
} from '../issues/entities/issue.entity.js';
import { Priority, TaskStatus } from '../tasks/entities/task.entity.js';
import { Role } from '../users/entities/user.entity.js';

// ─── Enums ──────────────────────────────────────────────────────────
// Built from the TypeScript enums in the entities, so the values live in one place.

export const roleEnum = pgEnum('role', Role);
export const taskStatusEnum = pgEnum('task_status', TaskStatus);
export const priorityEnum = pgEnum('priority', Priority);
export const issueCategoryEnum = pgEnum('issue_category', IssueCategory);
export const issueSeverityEnum = pgEnum('issue_severity', IssueSeverity);
export const issueStatusEnum = pgEnum('issue_status', IssueStatus);

// ─── Column helpers ─────────────────────────────────────────────────

const id = () => uuid().primaryKey().defaultRandom();
const utc = () => timestamp({ withTimezone: true, mode: 'date' });
const createdAt = () => utc().notNull().defaultNow();
const updatedAt = () =>
  utc()
    .notNull()
    .defaultNow()
    .$onUpdate(() => new Date());

// ─── Tables ─────────────────────────────────────────────────────────

export const users = pgTable('users', {
  id: id(),
  name: text().notNull(),
  email: text().notNull().unique(),
  /** Server-only. Never returned by the API. */
  passwordHash: text().notNull(),
  role: roleEnum().notNull().default(Role.EMPLOYEE),
  phone: text(),
  avatarUrl: text(),
  /** Last known GPS position, for the manager's team map. */
  lastLat: doublePrecision(),
  lastLng: doublePrecision(),
  lastSeenAt: utc(),
  isActive: boolean().notNull().default(true),
  createdAt: createdAt(),
  updatedAt: updatedAt(),
});

/** One row per refresh token: a login creates one, and so does every refresh. */
export const refreshTokens = pgTable(
  'refresh_tokens',
  {
    id: id(),
    userId: uuid()
      .notNull()
      .references(() => users.id, { onDelete: 'cascade' }),
    /** SHA-256 of the token. The token itself is never stored. */
    tokenHash: text().notNull().unique(),
    expiresAt: utc().notNull(),
    /** Set when the token is used (each works once) or the user logs out. */
    revokedAt: utc(),
    createdAt: createdAt(),
  },
  (t) => [index().on(t.userId)],
);

export const tasks = pgTable(
  'tasks',
  {
    id: id(),
    title: text().notNull(),
    description: text(),
    status: taskStatusEnum().notNull().default(TaskStatus.PENDING),
    priority: priorityEnum().notNull().default(Priority.MEDIUM),
    dueAt: utc().notNull(),
    locationName: text(),
    lat: doublePrecision(),
    lng: doublePrecision(),
    assigneeId: uuid()
      .notNull()
      .references(() => users.id),
    createdById: uuid()
      .notNull()
      .references(() => users.id),
    completedAt: utc(),
    /** Server-only. Set by the deadline cron so each reminder is sent once. */
    reminded24hAt: utc(),
    reminded1hAt: utc(),
    createdAt: createdAt(),
    updatedAt: updatedAt(),
  },
  (t) => [index().on(t.assigneeId, t.status), index().on(t.dueAt)],
);

/** One entry per status change. Rows are never edited, so no updatedAt. */
export const taskActivities = pgTable(
  'task_activities',
  {
    id: id(),
    taskId: uuid()
      .notNull()
      .references(() => tasks.id, { onDelete: 'cascade' }),
    userId: uuid()
      .notNull()
      .references(() => users.id),
    /** Null for the first entry, when the task is created. */
    fromStatus: taskStatusEnum(),
    toStatus: taskStatusEnum().notNull(),
    note: text(),
    /** Where the user was when they made the change. */
    lat: doublePrecision(),
    lng: doublePrecision(),
    createdAt: createdAt(),
  },
  (t) => [index().on(t.taskId, t.createdAt)],
);

export const issues = pgTable(
  'issues',
  {
    id: id(),
    title: text().notNull(),
    description: text().notNull(),
    category: issueCategoryEnum().notNull(),
    severity: issueSeverityEnum().notNull(),
    status: issueStatusEnum().notNull().default(IssueStatus.OPEN),
    lat: doublePrecision(),
    lng: doublePrecision(),
    address: text(),
    taskId: uuid().references(() => tasks.id, { onDelete: 'set null' }),
    reportedById: uuid()
      .notNull()
      .references(() => users.id),
    /** Who has to fix it. Null until a manager assigns someone. */
    assigneeId: uuid().references(() => users.id),
    resolvedById: uuid().references(() => users.id),
    resolvedAt: utc(),
    createdAt: createdAt(),
    updatedAt: updatedAt(),
  },
  (t) => [
    index().on(t.reportedById, t.status),
    index().on(t.assigneeId, t.status),
  ],
);

/** One uploaded photo. The file itself is on disk, at `imagePath`. */
export const attachments = pgTable(
  'attachments',
  {
    id: id(),
    /** Server-only. The full path of the file, inside UPLOAD_DIR. */
    imagePath: text().notNull(),
    mimeType: text().notNull(),
    sizeBytes: integer().notNull(),
    /** Exactly one of taskId and issueId is set. */
    taskId: uuid().references(() => tasks.id, { onDelete: 'cascade' }),
    issueId: uuid().references(() => issues.id, { onDelete: 'cascade' }),
    uploadedById: uuid()
      .notNull()
      .references(() => users.id),
    createdAt: createdAt(),
  },
  (t) => [index().on(t.taskId), index().on(t.issueId)],
);
