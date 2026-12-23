import {
  BadRequestException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { getDrizzleToken } from '@nestjs/drizzle';
import { type SQL } from 'drizzle-orm';
import { PgDialect } from 'drizzle-orm/pg-core';
import { Test, TestingModule } from '@nestjs/testing';
import { Role } from '../users/entities/user.entity.js';
import type { CreateIssueDto } from './dto/create-issue.dto.js';
import {
  IssueCategory,
  IssueSeverity,
  IssueStatus,
} from './entities/issue.entity.js';
import { IssuesService } from './issues.service.js';

/**
 * A stand-in database. Each query (select, insert, update or delete) resolves
 * to the next entry of `results`, in the order the service starts them.
 * `calls` records every builder call.
 */
function scriptedDb(...results: unknown[][]) {
  const calls: { method: string; args: unknown[] }[] = [];
  const queue = [...results];

  const start = (method: string) =>
    vi.fn(() => {
      const result = queue.shift();
      if (!result) throw new Error(`unexpected ${method}() query`);

      const query: Record<string, unknown> = {
        // Drizzle's real query builder is awaitable the same way, so the fake must be too.
        // oxlint-disable-next-line unicorn/no-thenable
        then: (resolve: (v: unknown) => void, reject: (e: unknown) => void) =>
          Promise.resolve(result).then(resolve, reject),
      };
      for (const step of [
        'from',
        'innerJoin',
        'leftJoin',
        'where',
        'orderBy',
        'limit',
        'offset',
        'values',
        'set',
        'returning',
      ]) {
        query[step] = (...args: unknown[]) => {
          calls.push({ method: step, args });
          return query;
        };
      }
      return query;
    });

  const db = {
    select: start('select'),
    insert: start('insert'),
    update: start('update'),
    delete: start('delete'),
  };
  return { db, calls };
}

const ISSUE_ID = '11111111-1111-4111-8111-111111111111';
const EMPLOYEE_ID = '22222222-2222-4222-8222-222222222222';
const MANAGER_ID = '33333333-3333-4333-8333-333333333333';
const TASK_ID = '44444444-4444-4444-8444-444444444444';

const manager = { id: MANAGER_ID, role: Role.MANAGER };
const employee = { id: EMPLOYEE_ID, role: Role.EMPLOYEE };
const otherEmployee = { id: TASK_ID, role: Role.EMPLOYEE };

const openIssue = {
  id: ISSUE_ID,
  status: IssueStatus.OPEN,
  reportedById: EMPLOYEE_ID,
  assigneeId: null as string | null,
};
const resolvedIssue = { ...openIssue, status: IssueStatus.RESOLVED };

const createBody = {
  title: 'Broken gate',
  description: 'The site gate lock is jammed shut.',
  category: IssueCategory.ACCESS,
  severity: IssueSeverity.MEDIUM,
} satisfies CreateIssueDto;

async function createService(db: unknown) {
  const module: TestingModule = await Test.createTestingModule({
    providers: [IssuesService, { provide: getDrizzleToken(), useValue: db }],
  }).compile();
  return module.get(IssuesService);
}

describe('IssuesService.create', () => {
  it('saves the logged-in user as the reporter and answers with the issue', async () => {
    // Queries in order: task check, insert, findOne.
    const { db, calls } = scriptedDb(
      [{ assigneeId: EMPLOYEE_ID }],
      [{ id: ISSUE_ID }],
      [openIssue],
    );
    const service = await createService(db);
    const body = { ...createBody, taskId: TASK_ID };

    await expect(service.create(body, employee)).resolves.toEqual(openIssue);
    expect(calls).toContainEqual({
      method: 'values',
      args: [{ ...body, reportedById: EMPLOYEE_ID }],
    });
  });

  it.each([
    ['an unknown task', []],
    ["someone else's task", [{ assigneeId: MANAGER_ID }]],
  ])('rejects %s and inserts nothing', async (_, task) => {
    const { db } = scriptedDb(task);
    const service = await createService(db);

    await expect(
      service.create({ ...createBody, taskId: TASK_ID }, employee),
    ).rejects.toThrow(BadRequestException);
    expect(db.insert).not.toHaveBeenCalled();
  });
});

describe('IssuesService.findAll', () => {
  it('wraps the rows in { data, meta } and caps limit at 50', async () => {
    const { db, calls } = scriptedDb([openIssue], [{ total: 120 }]);
    const service = await createService(db);

    await expect(
      service.findAll({ page: '3', limit: '500' }, manager),
    ).resolves.toEqual({
      data: [openIssue],
      meta: { page: 3, limit: 50, total: 120, totalPages: 3 },
    });
    expect(calls).toContainEqual({ method: 'offset', args: [100] });
  });

  it.each([
    [{ status: 'DONE' }, 'status has invalid value(s): DONE'],
    [{ category: 'WEATHER' }, 'category has invalid value(s): WEATHER'],
    [{ severity: 'LOW,URGENT' }, 'severity has invalid value(s): URGENT'],
    [{ reportedById: '42' }, 'reportedById must be a UUID'],
    [{ assigneeId: '42' }, 'assigneeId must be a UUID'],
    [
      { sort: 'secret:asc' },
      'sort must be one of createdAt, updatedAt, severity, title with :asc or :desc',
    ],
  ])('rejects %o with a 400 before querying', async (query, message) => {
    const { db } = scriptedDb();
    const service = await createService(db);

    await expect(service.findAll(query, manager)).rejects.toThrow(
      new BadRequestException(message),
    );
    expect(db.select).not.toHaveBeenCalled();
  });
});

describe('IssuesService.findAll visibility', () => {
  /** The SQL condition findAll sends for this query and user. */
  async function whereFor(query: object, user: typeof manager) {
    const { db, calls } = scriptedDb([], [{ total: 0 }]);
    const service = await createService(db);
    await service.findAll(query, user);
    const where = calls.find((c) => c.method === 'where')!.args[0];
    return where ? new PgDialect().sqlToQuery(where as SQL) : undefined;
  }

  it('gives a manager every issue', async () => {
    expect(await whereFor({}, manager)).toBeUndefined();
  });

  it('gives an employee what they reported or are assigned to', async () => {
    const where = await whereFor({}, employee);
    expect(where?.sql).toMatch(/reported.+ = \$1 or .+assignee.+ = \$2/i);
    expect(where?.params).toEqual([EMPLOYEE_ID, EMPLOYEE_ID]);
  });

  it.each(['reportedById', 'assigneeId'])(
    'keeps the employee limit when filtering by %s',
    async (field) => {
      const where = await whereFor({ [field]: MANAGER_ID }, employee);
      expect(where?.sql).toMatch(/ or .+ and /);
      expect(where?.params).toEqual([EMPLOYEE_ID, EMPLOYEE_ID, MANAGER_ID]);
    },
  );
});

describe('IssuesService.findOne', () => {
  it('shows the issue to its assignee', async () => {
    const assigned = { ...openIssue, assigneeId: otherEmployee.id };
    const { db } = scriptedDb([assigned]);
    const service = await createService(db);

    await expect(service.findOne(ISSUE_ID, otherEmployee)).resolves.toEqual(
      assigned,
    );
  });

  it.each([
    ['the reporter', employee],
    ['a manager', manager],
  ])('shows the issue to %s', async (_, user) => {
    const { db } = scriptedDb([openIssue]);
    const service = await createService(db);

    await expect(service.findOne(ISSUE_ID, user)).resolves.toEqual(openIssue);
  });

  it('refuses another employee', async () => {
    const { db } = scriptedDb([openIssue]);
    const service = await createService(db);

    await expect(service.findOne(ISSUE_ID, otherEmployee)).rejects.toThrow(
      ForbiddenException,
    );
  });
});

describe('IssuesService.update', () => {
  it('rejects an empty body with a 400 before querying', async () => {
    const { db } = scriptedDb();
    const service = await createService(db);

    await expect(service.update(ISSUE_ID, {}, manager)).rejects.toThrow(
      new BadRequestException('Send at least one field to change'),
    );
    expect(db.select).not.toHaveBeenCalled();
  });

  it('lets a manager assign an active user', async () => {
    const { db, calls } = scriptedDb(
      [openIssue],
      [{ isActive: true }],
      [],
      [openIssue],
    );
    const service = await createService(db);

    await service.update(ISSUE_ID, { assigneeId: EMPLOYEE_ID }, manager);

    expect(calls).toContainEqual({
      method: 'set',
      args: [{ assigneeId: EMPLOYEE_ID }],
    });
  });

  it.each([
    ['unknown', []],
    ['inactive', [{ isActive: false }]],
  ])('rejects an %s assignee', async (_, user) => {
    const { db } = scriptedDb([openIssue], user);
    const service = await createService(db);

    await expect(
      service.update(ISSUE_ID, { assigneeId: EMPLOYEE_ID }, manager),
    ).rejects.toThrow(BadRequestException);
    expect(db.update).not.toHaveBeenCalled();
  });

  it.each([EMPLOYEE_ID, null])(
    'refuses an assignee change by an employee (%s)',
    async (assigneeId) => {
      const { db } = scriptedDb();
      const service = await createService(db);

      await expect(
        service.update(ISSUE_ID, { assigneeId }, employee),
      ).rejects.toThrow(ForbiddenException);
    },
  );

  it('refuses edits by the assignee', async () => {
    const { db } = scriptedDb([{ ...openIssue, assigneeId: otherEmployee.id }]);
    const service = await createService(db);

    await expect(
      service.update(ISSUE_ID, { title: 'New title' }, otherEmployee),
    ).rejects.toThrow(ForbiddenException);
    expect(db.update).not.toHaveBeenCalled();
  });

  it('saves the logged-in manager as the resolver', async () => {
    const { db, calls } = scriptedDb([openIssue], [], [resolvedIssue]);
    const service = await createService(db);

    await service.update(ISSUE_ID, { status: IssueStatus.RESOLVED }, manager);

    expect(calls).toContainEqual({
      method: 'set',
      args: [
        {
          status: IssueStatus.RESOLVED,
          resolvedById: MANAGER_ID,
          resolvedAt: expect.any(Date),
        },
      ],
    });
  });

  it('keeps the first resolver when resolved again', async () => {
    const { db } = scriptedDb([resolvedIssue]);
    const service = await createService(db);

    await expect(
      service.update(ISSUE_ID, { status: IssueStatus.RESOLVED }, manager),
    ).resolves.toEqual(resolvedIssue);
    expect(db.update).not.toHaveBeenCalled();
  });

  it('clears the resolver when a resolved issue is acknowledged again', async () => {
    const { db, calls } = scriptedDb([resolvedIssue], [], [openIssue]);
    const service = await createService(db);

    await service.update(
      ISSUE_ID,
      { status: IssueStatus.ACKNOWLEDGED },
      manager,
    );

    expect(calls).toContainEqual({
      method: 'set',
      args: [
        {
          status: IssueStatus.ACKNOWLEDGED,
          resolvedById: null,
          resolvedAt: null,
        },
      ],
    });
  });

  it('refuses a status change by an employee', async () => {
    const { db } = scriptedDb([openIssue]);
    const service = await createService(db);

    await expect(
      service.update(ISSUE_ID, { status: IssueStatus.RESOLVED }, employee),
    ).rejects.toThrow(ForbiddenException);
    expect(db.update).not.toHaveBeenCalled();
  });

  it('lets the assignee resolve the issue', async () => {
    const assigned = { ...openIssue, assigneeId: otherEmployee.id };
    const { db, calls } = scriptedDb([assigned], [], [assigned]);
    const service = await createService(db);

    await service.update(
      ISSUE_ID,
      { status: IssueStatus.RESOLVED },
      otherEmployee,
    );

    expect(calls).toContainEqual({
      method: 'set',
      args: [
        {
          status: IssueStatus.RESOLVED,
          resolvedById: otherEmployee.id,
          resolvedAt: expect.any(Date),
        },
      ],
    });
  });

  it.each([
    ['acknowledge', { status: IssueStatus.ACKNOWLEDGED }],
    ['resolve and edit', { status: IssueStatus.RESOLVED, title: 'New title' }],
  ])('refuses to let the assignee %s', async (_, body) => {
    const { db } = scriptedDb([{ ...openIssue, assigneeId: otherEmployee.id }]);
    const service = await createService(db);

    await expect(service.update(ISSUE_ID, body, otherEmployee)).rejects.toThrow(
      ForbiddenException,
    );
    expect(db.update).not.toHaveBeenCalled();
  });

  it("refuses to edit someone else's issue", async () => {
    const { db } = scriptedDb([openIssue]);
    const service = await createService(db);

    await expect(
      service.update(ISSUE_ID, { title: 'New title' }, otherEmployee),
    ).rejects.toThrow(ForbiddenException);
    expect(db.update).not.toHaveBeenCalled();
  });

  it('changes other fields without touching the resolver', async () => {
    const { db, calls } = scriptedDb([resolvedIssue], [], [resolvedIssue]);
    const service = await createService(db);

    await service.update(ISSUE_ID, { title: 'New title' }, employee);

    expect(calls).toContainEqual({
      method: 'set',
      args: [{ title: 'New title' }],
    });
  });

  it('clears both coordinates when one is null', async () => {
    const { db, calls } = scriptedDb([openIssue], [], [openIssue]);
    const service = await createService(db);

    await service.update(ISSUE_ID, { lat: null }, employee);

    expect(calls).toContainEqual({
      method: 'set',
      args: [{ lat: null, lng: null }],
    });
  });

  it("rejects a task that isn't the reporter's", async () => {
    const { db } = scriptedDb([openIssue], [{ assigneeId: MANAGER_ID }]);
    const service = await createService(db);

    await expect(
      service.update(ISSUE_ID, { taskId: TASK_ID }, employee),
    ).rejects.toThrow(BadRequestException);
    expect(db.update).not.toHaveBeenCalled();
  });

  it('answers 404 for an unknown issue', async () => {
    const { db } = scriptedDb([]);
    const service = await createService(db);

    await expect(
      service.update(ISSUE_ID, { title: 'New title' }, employee),
    ).rejects.toThrow(new NotFoundException(`Issue ${ISSUE_ID} not found`));
  });
});

describe('IssuesService.remove', () => {
  it('deletes the issue and answers with it', async () => {
    const { db } = scriptedDb([openIssue], []);
    const service = await createService(db);

    await expect(service.remove(ISSUE_ID, manager)).resolves.toEqual(openIssue);
    expect(db.delete).toHaveBeenCalledOnce();
  });

  it('answers 404 for an unknown issue and deletes nothing', async () => {
    const { db } = scriptedDb([]);
    const service = await createService(db);

    await expect(service.remove(ISSUE_ID, manager)).rejects.toThrow(
      new NotFoundException(`Issue ${ISSUE_ID} not found`),
    );
    expect(db.delete).not.toHaveBeenCalled();
  });
});
