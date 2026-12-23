import {
  BadRequestException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { getDrizzleToken } from '@nestjs/drizzle';
import { Test, TestingModule } from '@nestjs/testing';
import { Role } from '../users/entities/user.entity.js';
import type { CreateTaskDto } from './dto/create-task.dto.js';
import { TaskStatus } from './entities/task.entity.js';
import { TasksService } from './tasks.service.js';

/**
 * A stand-in for Drizzle's query builder: every chained call returns the same
 * object, and awaiting it gives `rows` (or `[{ total }]` for the count query).
 */
function fakeDb(rows: unknown[], total: number) {
  const calls: { method: string; args: unknown[] }[] = [];
  const select = vi.fn((columns: Record<string, unknown>) => {
    const result = 'total' in columns ? [{ total }] : rows;
    const query: Record<string, unknown> = {
      // Drizzle's real query builder is awaitable the same way, so the fake must be too.
      // oxlint-disable-next-line unicorn/no-thenable
      then: (resolve: (v: unknown) => void, reject: (e: unknown) => void) =>
        Promise.resolve(result).then(resolve, reject),
    };
    for (const method of [
      'from',
      'innerJoin',
      'where',
      'orderBy',
      'limit',
      'offset',
    ]) {
      query[method] = (...args: unknown[]) => {
        calls.push({ method, args });
        return query;
      };
    }
    return query;
  });
  return { db: { select }, calls };
}

/**
 * A stand-in database for create, update and remove. Each query (select,
 * insert, update or delete) resolves to the next entry of `results`, in the
 * order the service starts them. `calls` records every builder call.
 */
function scriptedDb(...results: unknown[][]) {
  const calls: { method: string; args: unknown[] }[] = [];
  const queue = [...results];

  const start = (method: string) =>
    vi.fn((...args: unknown[]) => {
      calls.push({ method, args });
      const result = queue.shift();
      if (!result) throw new Error(`unexpected ${method}() query`);

      const query: Record<string, unknown> = {
        // oxlint-disable-next-line unicorn/no-thenable
        then: (resolve: (v: unknown) => void, reject: (e: unknown) => void) =>
          Promise.resolve(result).then(resolve, reject),
      };
      for (const step of [
        'from',
        'innerJoin',
        'where',
        'limit',
        'values',
        'set',
        'returning',
      ]) {
        query[step] = (...stepArgs: unknown[]) => {
          calls.push({ method: step, args: stepArgs });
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
    // Runs the callback on the same fake, so its queries use `results` too.
    transaction: (run: (tx: unknown) => Promise<unknown>) => run(db),
  };
  return { db, calls };
}

const TASK_ID = '11111111-1111-4111-8111-111111111111';
const EMPLOYEE_ID = '22222222-2222-4222-8222-222222222222';
const MANAGER_ID = '33333333-3333-4333-8333-333333333333';

const activeEmployee = [{ role: Role.EMPLOYEE, isActive: true }];
const activeManager = [{ role: Role.MANAGER, isActive: true }];
const taskRow = {
  id: TASK_ID,
  title: 'Fix water pump',
  assigneeId: EMPLOYEE_ID,
};

const manager = { id: MANAGER_ID, role: Role.MANAGER };
const employee = { id: EMPLOYEE_ID, role: Role.EMPLOYEE };
const otherEmployee = { id: TASK_ID, role: Role.EMPLOYEE };

const createBody = {
  title: 'Fix water pump',
  dueAt: new Date('2026-12-20T09:00:00Z'),
  assigneeId: EMPLOYEE_ID,
} satisfies CreateTaskDto;

async function createService(db: unknown) {
  const module: TestingModule = await Test.createTestingModule({
    providers: [TasksService, { provide: getDrizzleToken(), useValue: db }],
  }).compile();
  return module.get(TasksService);
}

describe('TasksService.findAll', () => {
  it('wraps the rows in { data, meta }', async () => {
    const rows = [{ id: 'a' }, { id: 'b' }];
    const { db } = fakeDb(rows, 45);
    const service = await createService(db);

    const result = await service.findAll({ page: '2', limit: '20' }, manager);

    expect(result).toEqual({
      data: rows,
      meta: { page: 2, limit: 20, total: 45, totalPages: 3 },
    });
  });

  it('skips (page - 1) * limit rows and caps limit at 50', async () => {
    const { db, calls } = fakeDb([], 0);
    const service = await createService(db);

    await service.findAll({ page: '3', limit: '500' }, manager);

    expect(calls).toContainEqual({ method: 'limit', args: [50] });
    expect(calls).toContainEqual({ method: 'offset', args: [100] });
  });

  it.each([
    [{ status: 'DONE' }, 'status has invalid value(s): DONE'],
    [{ priority: 'LOW,CRITICAL' }, 'priority has invalid value(s): CRITICAL'],
    [{ assigneeId: '42' }, 'assigneeId must be a UUID'],
    [{ dueBefore: 'tomorrow' }, 'dueBefore must be an ISO 8601 date'],
    [
      { sort: 'secret:asc' },
      'sort must be one of dueAt, createdAt, updatedAt, priority, title with :asc or :desc',
    ],
    [{ page: '0' }, 'page must be a positive integer'],
  ])('rejects %o with a 400 before querying', async (query, message) => {
    const { db } = fakeDb([], 0);
    const service = await createService(db);

    await expect(service.findAll(query, manager)).rejects.toThrow(
      new BadRequestException(message),
    );
    expect(db.select).not.toHaveBeenCalled();
  });
});

describe('TasksService.create', () => {
  it('saves the logged-in manager as the creator and answers with the task', async () => {
    // Queries in order: assignee check, insert, findOne.
    const { db, calls } = scriptedDb(
      activeEmployee,
      [{ id: TASK_ID }],
      [taskRow],
    );
    const service = await createService(db);

    await expect(service.create(createBody, manager)).resolves.toEqual(taskRow);
    expect(calls).toContainEqual({
      method: 'values',
      args: [{ ...createBody, createdById: MANAGER_ID }],
    });
  });

  it.each([
    ['an unknown assignee', []],
    ['an inactive assignee', [{ role: Role.EMPLOYEE, isActive: false }]],
    ['a manager as assignee', activeManager],
  ])('rejects %s with a 400 and inserts nothing', async (_, assignee) => {
    const { db } = scriptedDb(assignee);
    const service = await createService(db);

    await expect(service.create(createBody, manager)).rejects.toThrow(
      new BadRequestException(
        'assigneeId must be the id of an active employee',
      ),
    );
    expect(db.insert).not.toHaveBeenCalled();
  });
});

describe('TasksService.findOne', () => {
  it.each([
    ['the assignee', employee],
    ['a manager', manager],
  ])('shows the task to %s', async (_, user) => {
    const { db } = scriptedDb([taskRow]);
    const service = await createService(db);

    await expect(service.findOne(TASK_ID, user)).resolves.toEqual(taskRow);
  });

  it('refuses another employee', async () => {
    const { db } = scriptedDb([taskRow]);
    const service = await createService(db);

    await expect(service.findOne(TASK_ID, otherEmployee)).rejects.toThrow(
      ForbiddenException,
    );
  });
});

describe('TasksService.update', () => {
  it('rejects an empty body with a 400 before querying', async () => {
    const { db } = scriptedDb();
    const service = await createService(db);

    await expect(service.update(TASK_ID, {}, manager)).rejects.toThrow(
      new BadRequestException('Send at least one field to change'),
    );
    expect(db.update).not.toHaveBeenCalled();
  });

  it('clears the reminder marks when the deadline changes', async () => {
    const dueAt = new Date('2026-12-24T09:00:00Z');
    const { db, calls } = scriptedDb([{ id: TASK_ID }], [taskRow]);
    const service = await createService(db);

    await service.update(TASK_ID, { dueAt }, manager);

    expect(calls).toContainEqual({
      method: 'set',
      args: [{ dueAt, reminded24hAt: null, reminded1hAt: null }],
    });
  });

  it('leaves the reminder marks alone otherwise', async () => {
    const { db, calls } = scriptedDb([{ id: TASK_ID }], [taskRow]);
    const service = await createService(db);

    await service.update(TASK_ID, { title: 'New title' }, manager);

    expect(calls).toContainEqual({
      method: 'set',
      args: [{ title: 'New title' }],
    });
  });

  it('checks a new assignee before updating', async () => {
    const { db } = scriptedDb([]);
    const service = await createService(db);

    await expect(
      service.update(TASK_ID, { assigneeId: EMPLOYEE_ID }, manager),
    ).rejects.toThrow(BadRequestException);
    expect(db.update).not.toHaveBeenCalled();
  });

  it('answers 404 for an unknown task', async () => {
    const { db } = scriptedDb([]);
    const service = await createService(db);

    await expect(
      service.update(TASK_ID, { title: 'New title' }, manager),
    ).rejects.toThrow(new NotFoundException(`Task ${TASK_ID} not found`));
  });
});

describe('TasksService.updateStatus', () => {
  const pendingTask = { ...taskRow, status: TaskStatus.PENDING };

  it('logs a new activity for a note on the same status', async () => {
    const { db, calls } = scriptedDb([pendingTask], [], [], [pendingTask]);
    const service = await createService(db);

    await service.updateStatus(
      TASK_ID,
      { status: TaskStatus.PENDING, note: ' Waiting for parts ' },
      employee,
    );

    expect(calls).toContainEqual({
      method: 'values',
      args: [
        {
          taskId: TASK_ID,
          userId: EMPLOYEE_ID,
          fromStatus: TaskStatus.PENDING,
          toStatus: TaskStatus.PENDING,
          note: 'Waiting for parts',
          lat: null,
          lng: null,
        },
      ],
    });
  });

  it.each([undefined, '   '])(
    'rejects the same status without a note (%j)',
    async (note) => {
      const { db } = scriptedDb([pendingTask]);
      const service = await createService(db);

      await expect(
        service.updateStatus(
          TASK_ID,
          { status: TaskStatus.PENDING, note },
          employee,
        ),
      ).rejects.toThrow(BadRequestException);
      expect(db.insert).not.toHaveBeenCalled();
    },
  );
});

describe('TasksService.remove', () => {
  it('cancels the task instead of deleting it', async () => {
    const { db, calls } = scriptedDb([{ id: TASK_ID }], [taskRow]);
    const service = await createService(db);

    await expect(service.remove(TASK_ID, manager)).resolves.toEqual(taskRow);
    expect(calls).toContainEqual({
      method: 'set',
      args: [{ status: TaskStatus.CANCELLED }],
    });
    expect(db.delete).not.toHaveBeenCalled();
  });

  it('answers 404 for an unknown task', async () => {
    const { db } = scriptedDb([]);
    const service = await createService(db);

    await expect(service.remove(TASK_ID, manager)).rejects.toThrow(
      new NotFoundException(`Task ${TASK_ID} not found`),
    );
  });
});
