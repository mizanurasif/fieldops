import { BadRequestException, NotFoundException } from '@nestjs/common';
import { getDrizzleToken } from '@nestjs/drizzle';
import { Test, TestingModule } from '@nestjs/testing';
import { TaskStatus } from '../tasks/entities/task.entity.js';
import { UsersService } from './users.service.js';

/**
 * A stand-in database. Each select() resolves to the next entry of `results`,
 * in the order the service starts them. `calls` records every builder call.
 */
function scriptedDb(...results: unknown[][]) {
  const calls: { method: string; args: unknown[] }[] = [];
  const queue = [...results];

  const select = vi.fn((columns: Record<string, unknown>) => {
    calls.push({ method: 'select', args: [columns] });
    const result = queue.shift();
    if (!result) throw new Error('unexpected select() query');

    const query: Record<string, unknown> = {
      // Drizzle's real query builder is awaitable the same way, so the fake must be too.
      // oxlint-disable-next-line unicorn/no-thenable
      then: (resolve: (v: unknown) => void, reject: (e: unknown) => void) =>
        Promise.resolve(result).then(resolve, reject),
    };
    for (const step of [
      'from',
      'leftJoin',
      'where',
      'groupBy',
      'orderBy',
      'limit',
      'offset',
    ]) {
      query[step] = (...args: unknown[]) => {
        calls.push({ method: step, args });
        return query;
      };
    }
    return query;
  });
  return { db: { select }, calls };
}

const EMPLOYEE_ID = '22222222-2222-4222-8222-222222222222';
const employee = { id: EMPLOYEE_ID, name: 'Rahim Uddin' };

async function createService(db: unknown) {
  const module: TestingModule = await Test.createTestingModule({
    providers: [UsersService, { provide: getDrizzleToken(), useValue: db }],
  }).compile();
  return module.get(UsersService);
}

describe('UsersService.findAll', () => {
  it('wraps the rows in { data, meta } and caps limit at 50', async () => {
    const rows = [{ ...employee, activeTaskCount: 3 }];
    const { db, calls } = scriptedDb(rows, [{ total: 60 }]);
    const service = await createService(db);

    await expect(service.findAll({ page: '2', limit: '500' })).resolves.toEqual(
      { data: rows, meta: { page: 2, limit: 50, total: 60, totalPages: 2 } },
    );
    expect(calls).toContainEqual({ method: 'offset', args: [50] });
  });

  it('never selects the password hash', async () => {
    const { db, calls } = scriptedDb([], [{ total: 0 }]);
    const service = await createService(db);

    await service.findAll({});

    expect(calls[0].args[0]).not.toHaveProperty('passwordHash');
  });

  it.each([
    [{ page: '0' }, 'page must be a positive integer'],
    [
      { sort: 'passwordHash:asc' },
      'sort must be one of name, lastSeenAt, createdAt with :asc or :desc',
    ],
  ])('rejects %o with a 400 before querying', async (query, message) => {
    const { db } = scriptedDb();
    const service = await createService(db);

    await expect(service.findAll(query)).rejects.toThrow(
      new BadRequestException(message),
    );
    expect(db.select).not.toHaveBeenCalled();
  });
});

describe('UsersService.findOne', () => {
  it('counts tasks per status, with 0 for the missing ones', async () => {
    const { db } = scriptedDb(
      [employee],
      [
        { status: TaskStatus.PENDING, count: 2 },
        { status: TaskStatus.IN_PROGRESS, count: 1 },
        { status: TaskStatus.COMPLETED, count: 5 },
      ],
    );
    const service = await createService(db);

    await expect(service.findOne(EMPLOYEE_ID)).resolves.toEqual({
      ...employee,
      activeTaskCount: 3,
      taskCounts: { PENDING: 2, IN_PROGRESS: 1, COMPLETED: 5, CANCELLED: 0 },
    });
  });

  it('answers 404 for an unknown employee', async () => {
    const { db } = scriptedDb([], []);
    const service = await createService(db);

    await expect(service.findOne(EMPLOYEE_ID)).rejects.toThrow(
      new NotFoundException(`Employee ${EMPLOYEE_ID} not found`),
    );
  });
});
