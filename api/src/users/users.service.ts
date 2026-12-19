import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectDrizzle } from '@nestjs/drizzle';
import {
  and,
  asc,
  count,
  desc,
  eq,
  ilike,
  inArray,
  or,
  sql,
} from 'drizzle-orm';
import {
  escapeLike,
  paginated,
  parsePage,
  parseSort,
  type Paginated,
} from '../common/pagination.js';
import type { Database } from '../db/database.js';
import { tasks, users } from '../db/schema.js';
import { ACTIVE_STATUSES, TaskStatus } from '../tasks/entities/task.entity.js';
import {
  Role,
  type UserListItem,
  type UserProfile,
} from './entities/user.entity.js';

/** Query string of GET /users. Every value arrives as a string. */
export interface UserListQuery {
  page?: string;
  limit?: string;
  /** Case-insensitive match on name and email. */
  search?: string;
  /** `field:asc` or `field:desc`. Default `name:asc`. */
  sort?: string;
}

/** The columns `?sort=` may use. */
const SORT_COLUMNS = {
  name: users.name,
  lastSeenAt: users.lastSeenAt,
  createdAt: users.createdAt,
} as const;
type SortField = keyof typeof SORT_COLUMNS;
const SORT_FIELDS = Object.keys(SORT_COLUMNS) as SortField[];

/** Listed column by column, so passwordHash is never sent to the app by accident. */
export const userColumns = {
  id: users.id,
  name: users.name,
  email: users.email,
  role: users.role,
  phone: users.phone,
  avatarUrl: users.avatarUrl,
  lastLat: users.lastLat,
  lastLng: users.lastLng,
  lastSeenAt: users.lastSeenAt,
  isActive: users.isActive,
};

@Injectable()
export class UsersService {
  constructor(@InjectDrizzle() private readonly db: Database) {}

  /** GET /users: the employees, with search, sort and pagination. */
  async findAll(query: UserListQuery): Promise<Paginated<UserListItem>> {
    // Check the query string first, so bad input is a 400 and not a 500.
    const page = parsePage(query.page, query.limit);
    const sort = parseSort(query.sort, SORT_FIELDS, {
      field: 'name',
      direction: 'asc',
    });
    const search = query.search?.trim();

    const where = and(
      eq(users.role, Role.EMPLOYEE),
      search
        ? or(
            ilike(users.name, `%${escapeLike(search)}%`),
            ilike(users.email, `%${escapeLike(search)}%`),
          )
        : undefined,
    );

    const orderBy = sort.direction === 'asc' ? asc : desc;

    const [data, [{ total }]] = await Promise.all([
      this.db
        .select({ ...userColumns, activeTaskCount: count(tasks.id) })
        .from(users)
        // Left join: an employee without active tasks must still be listed.
        .leftJoin(
          tasks,
          and(
            eq(tasks.assigneeId, users.id),
            inArray(tasks.status, ACTIVE_STATUSES),
          ),
        )
        .where(where)
        // The join gives one row per task; this folds them into one per user.
        .groupBy(users.id)
        .orderBy(
          // Employees who were never seen go last in both directions.
          sql`${orderBy(SORT_COLUMNS[sort.field])} nulls last`,
          // id breaks ties, so a row never shows up on two pages.
          asc(users.id),
        )
        .limit(page.limit)
        .offset(page.offset),
      this.db.select({ total: count() }).from(users).where(where),
    ]);

    return paginated(data, total, page);
  }

  /** GET /users/:id: an employee's profile. 404 for a manager's id too. */
  async findOne(id: string): Promise<UserProfile> {
    const [[user], rows] = await Promise.all([
      this.db
        .select(userColumns)
        .from(users)
        .where(and(eq(users.id, id), eq(users.role, Role.EMPLOYEE)))
        .limit(1),
      this.db
        .select({ status: tasks.status, count: count() })
        .from(tasks)
        .where(eq(tasks.assigneeId, id))
        .groupBy(tasks.status),
    ]);

    if (!user) throw new NotFoundException(`Employee ${id} not found`);

    // The query only returns statuses that have tasks, so start from zero.
    const taskCounts: Record<TaskStatus, number> = {
      [TaskStatus.PENDING]: 0,
      [TaskStatus.IN_PROGRESS]: 0,
      [TaskStatus.COMPLETED]: 0,
      [TaskStatus.CANCELLED]: 0,
    };
    for (const row of rows) taskCounts[row.status] = row.count;

    const activeTaskCount = ACTIVE_STATUSES.reduce(
      (sum, status) => sum + taskCounts[status],
      0,
    );
    return { ...user, activeTaskCount, taskCounts };
  }
}
