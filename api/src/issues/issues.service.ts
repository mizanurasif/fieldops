import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { InjectDrizzle } from '@nestjs/drizzle';
import { and, asc, count, desc, eq, ilike, inArray, or } from 'drizzle-orm';
import { alias } from 'drizzle-orm/pg-core';
import type { AuthUser } from '../auth/current-user.decorator.js';
import {
  escapeLike,
  paginated,
  parseEnumList,
  parsePage,
  parseSort,
  parseUuid,
  type Paginated,
} from '../common/pagination.js';
import type { Database } from '../db/database.js';
import { issues, tasks, users } from '../db/schema.js';
import { Role } from '../users/entities/user.entity.js';
import { CreateIssueDto } from './dto/create-issue.dto.js';
import { UpdateIssueDto } from './dto/update-issue.dto.js';
import {
  IssueCategory,
  IssueSeverity,
  IssueStatus,
  type IssueListItem,
} from './entities/issue.entity.js';

/** Query string of GET /issues. Every value arrives as a string. */
export interface IssueListQuery {
  page?: string;
  limit?: string;
  /** Comma list, e.g. `OPEN,ACKNOWLEDGED`. */
  status?: string;
  /** Comma list, e.g. `SAFETY,ACCESS`. */
  category?: string;
  /** Comma list, e.g. `MEDIUM,HIGH`. */
  severity?: string;
  reportedById?: string;
  assigneeId?: string;
  /** Case-insensitive match on title and description. */
  search?: string;
  /** `field:asc` or `field:desc`. Default `createdAt:desc`. */
  sort?: string;
}

/** The columns `?sort=` may use. Severity sorts LOW → HIGH (the enum's order). */
const SORT_COLUMNS = {
  createdAt: issues.createdAt,
  updatedAt: issues.updatedAt,
  severity: issues.severity,
  title: issues.title,
} as const;
type SortField = keyof typeof SORT_COLUMNS;
const SORT_FIELDS = Object.keys(SORT_COLUMNS) as SortField[];

// An issue points at three users, so users is joined three times under different names.
const reporter = alias(users, 'reporter');
const assignee = alias(users, 'assignee');
const resolver = alias(users, 'resolver');

const issuesColumns = {
  id: issues.id,
  title: issues.title,
  description: issues.description,
  category: issues.category,
  severity: issues.severity,
  status: issues.status,
  lat: issues.lat,
  lng: issues.lng,
  address: issues.address,
  taskId: issues.taskId,
  reportedById: issues.reportedById,
  reportedBy: { id: reporter.id, name: reporter.name },
  assigneeId: issues.assigneeId,
  assignee: { id: assignee.id, name: assignee.name },
  resolvedById: issues.resolvedById,
  resolvedBy: { id: resolver.id, name: resolver.name },
  resolvedAt: issues.resolvedAt,
};

@Injectable()
export class IssuesService {
  constructor(@InjectDrizzle() private readonly db: Database) {}

  /** POST /issues. Answers with the new issue in the same shape as GET /issues/:id. */
  async create(
    createIssueDto: CreateIssueDto,
    user: AuthUser,
  ): Promise<IssueListItem> {
    // Check the task first: an unknown id would otherwise be a foreign-key error (500).
    if (createIssueDto.taskId) {
      await this.checkTask(createIssueDto.taskId, user.id);
    }

    const [created] = await this.db
      .insert(issues)
      // Only the field values are wanted here, so dropping the DTO's class is fine.
      // oxlint-disable-next-line typescript/no-misused-spread
      .values({ ...createIssueDto, reportedById: user.id })
      .returning({ id: issues.id });

    // Read it back so the answer has reportedBy { id, name }.
    return this.findOne(created.id, user);
  }

  /**
   * GET /issues with filters, search, sort and pagination. Managers see every
   * issue; employees see only those they reported or are assigned to, and the
   * filters narrow that down.
   */
  async findAll(
    query: IssueListQuery,
    user: AuthUser,
  ): Promise<Paginated<IssueListItem>> {
    // Check the query string first, so bad input is a 400 and not a 500.
    const page = parsePage(query.page, query.limit);
    const status = parseEnumList('status', query.status, IssueStatus);
    const category = parseEnumList('category', query.category, IssueCategory);
    const severity = parseEnumList('severity', query.severity, IssueSeverity);
    const reportedById = parseUuid('reportedById', query.reportedById);
    const assigneeId = parseUuid('assigneeId', query.assigneeId);
    const sort = parseSort(query.sort, SORT_FIELDS, {
      field: 'createdAt',
      direction: 'desc',
    });
    const search = query.search?.trim();

    // and() skips undefined conditions, so a filter only applies when it was given.
    const where = and(
      // Always applied for an employee, whatever filters they send.
      user.role === Role.MANAGER
        ? undefined
        : or(eq(issues.reportedById, user.id), eq(issues.assigneeId, user.id)),
      status && inArray(issues.status, status),
      category && inArray(issues.category, category),
      severity && inArray(issues.severity, severity),
      reportedById ? eq(issues.reportedById, reportedById) : undefined,
      assigneeId ? eq(issues.assigneeId, assigneeId) : undefined,
      search
        ? or(
            ilike(issues.title, `%${escapeLike(search)}%`),
            ilike(issues.description, `%${escapeLike(search)}%`),
          )
        : undefined,
    );

    const orderBy = sort.direction === 'asc' ? asc : desc;

    const [data, [{ total }]] = await Promise.all([
      this.db
        .select(issuesColumns)
        .from(issues)
        .innerJoin(reporter, eq(issues.reportedById, reporter.id))
        .leftJoin(assignee, eq(issues.assigneeId, assignee.id))
        .leftJoin(resolver, eq(issues.resolvedById, resolver.id))
        .where(where)
        // id breaks ties, so a row never shows up on two pages.
        .orderBy(orderBy(SORT_COLUMNS[sort.field]), asc(issues.id))
        .limit(page.limit)
        .offset(page.offset),
      this.db.select({ total: count() }).from(issues).where(where),
    ]);

    return paginated(data, total, page);
  }

  /**
   * GET /issues/:id. An employee may only open an issue they
   * reported or are assigned to.
   */
  async findOne(id: string, user: AuthUser): Promise<IssueListItem> {
    const [issue] = await this.db
      .select(issuesColumns)
      .from(issues)
      .innerJoin(reporter, eq(issues.reportedById, reporter.id))
      // Left joins: an issue without an assignee or resolver must still be found.
      .leftJoin(assignee, eq(issues.assigneeId, assignee.id))
      .leftJoin(resolver, eq(issues.resolvedById, resolver.id))
      .where(eq(issues.id, id))
      .limit(1);

    if (!issue) throw new NotFoundException(`Issue ${id} not found`);
    if (
      user.role !== Role.MANAGER &&
      issue.reportedById !== user.id &&
      issue.assigneeId !== user.id
    ) {
      throw new ForbiddenException(
        'You did not report this issue and are not assigned to it',
      );
    }
    return issue;
  }

  /**
   * PATCH /issues/:id. Only the fields in the body change. An employee may only
   * edit an issue they reported. Only a manager may change the status or the
   * assignee, except that the assignee may set RESOLVED. The one who resolves
   * the issue is saved as the resolver.
   */
  async update(
    id: string,
    updateIssueDto: UpdateIssueDto,
    user: AuthUser,
  ): Promise<IssueListItem> {
    // Every field is optional, so `{}` passes validation; Drizzle would throw
    // "No values to set" (a 500), so answer 400 instead.
    if (Object.values(updateIssueDto).every((value) => value === undefined)) {
      throw new BadRequestException('Send at least one field to change');
    }
    const { status, lat, lng, ...fields } = updateIssueDto;
    if (fields.assigneeId !== undefined && user.role !== Role.MANAGER) {
      throw new ForbiddenException('Only a manager can change the assignee');
    }

    const issue = await this.findOne(id, user);
    if (user.role !== Role.MANAGER) {
      // The assignee may say "I fixed it", but not acknowledge the issue.
      const mayResolve =
        status === IssueStatus.RESOLVED && issue.assigneeId === user.id;
      if (status && !mayResolve) {
        throw new ForbiddenException(
          'Only a manager can change the status, or the assignee to RESOLVED',
        );
      }
      // findOne also lets the assignee read the issue, but not edit it.
      const editsFields = Object.values({ lat, lng, ...fields }).some(
        (value) => value !== undefined,
      );
      if (editsFields && issue.reportedById !== user.id) {
        throw new ForbiddenException('You did not report this issue');
      }
    }
    if (fields.assigneeId) await this.checkAssignee(fields.assigneeId);
    if (fields.taskId) await this.checkTask(fields.taskId, issue.reportedById);

    // Coordinates are a pair: clearing one clears both.
    const coordinates =
      lat === undefined && lng === undefined
        ? {}
        : { lat: lat ?? null, lng: lng ?? null };

    // Skipped when the status stays the same, so resolving twice keeps the
    // first resolver. Going back to ACKNOWLEDGED clears the resolver.
    const statusChange =
      status && status !== issue.status
        ? {
            status,
            resolvedById: status === IssueStatus.RESOLVED ? user.id : null,
            resolvedAt: status === IssueStatus.RESOLVED ? new Date() : null,
          }
        : {};

    const changes = { ...fields, ...coordinates, ...statusChange };
    // Only an unchanged status was sent: there is nothing to save.
    if (Object.values(changes).every((value) => value === undefined)) {
      return issue;
    }

    await this.db.update(issues).set(changes).where(eq(issues.id, id));
    return this.findOne(id, user);
  }

  /**
   * DELETE /issues/:id. Deletes the row for good (issues have no CANCELLED
   * status) and answers with the issue as it was. Manager only.
   */
  async remove(id: string, user: AuthUser): Promise<IssueListItem> {
    const issue = await this.findOne(id, user);
    await this.db.delete(issues).where(eq(issues.id, id));
    return issue;
  }

  /** 400 unless `id` belongs to an active user (an employee or a manager). */
  private async checkAssignee(id: string): Promise<void> {
    const [user] = await this.db
      .select({ isActive: users.isActive })
      .from(users)
      .where(eq(users.id, id))
      .limit(1);

    if (!user?.isActive) {
      throw new BadRequestException(
        'assigneeId must be the id of an active user',
      );
    }
  }

  /** 400 unless the task exists and is assigned to the reporter. */
  private async checkTask(taskId: string, reporterId: string): Promise<void> {
    const [task] = await this.db
      .select({ assigneeId: tasks.assigneeId })
      .from(tasks)
      .where(eq(tasks.id, taskId))
      .limit(1);

    if (task?.assigneeId !== reporterId) {
      throw new BadRequestException(
        "taskId must be the id of one of the reporter's own tasks",
      );
    }
  }
}
