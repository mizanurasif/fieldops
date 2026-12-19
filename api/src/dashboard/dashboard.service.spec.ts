import { BadRequestException } from '@nestjs/common';
import { getDrizzleToken } from '@nestjs/drizzle';
import { Test } from '@nestjs/testing';
import { Priority, TaskStatus } from '../tasks/entities/task.entity.js';
import { Role } from '../users/entities/user.entity.js';
import { DashboardService } from './dashboard.service.js';

/**
 * A stand-in database. Each select() and each $count() resolves to the next
 * entry of its list, in the order the service starts them.
 */
function scriptedDb(selects: unknown[][], counts: number[]) {
  const select = vi.fn(() => {
    const result = selects.shift();
    if (!result) throw new Error('unexpected select() query');
    const query: Record<string, unknown> = {
      // Drizzle's real query builder is awaitable the same way, so the fake must be too.
      // oxlint-disable-next-line unicorn/no-thenable
      then: (resolve: (v: unknown) => void, reject: (e: unknown) => void) =>
        Promise.resolve(result).then(resolve, reject),
    };
    for (const step of [
      'from',
      'innerJoin',
      'where',
      'groupBy',
      'orderBy',
      'limit',
    ]) {
      query[step] = () => query;
    }
    return query;
  });
  return { select, $count: vi.fn(() => Promise.resolve(counts.shift())) };
}

async function createService(db: unknown) {
  const module = await Test.createTestingModule({
    providers: [DashboardService, { provide: getDrizzleToken(), useValue: db }],
  }).compile();
  return module.get(DashboardService);
}

const task = { id: 'task-1' };
const activity = { id: 'activity-1' };
const employee = { id: 'user-1', role: Role.EMPLOYEE };

describe('DashboardService', () => {
  it('builds the manager dashboard, with 0 for missing statuses and priorities', async () => {
    const service = await createService(
      scriptedDb(
        [
          [{ status: TaskStatus.PENDING, count: 4 }],
          [{ priority: Priority.URGENT, count: 2 }],
          [task],
          [activity],
        ],
        [1, 3, 5],
      ),
    );

    await expect(service.manager()).resolves.toEqual({
      statusCounts: { PENDING: 4, IN_PROGRESS: 0, COMPLETED: 0, CANCELLED: 0 },
      priorityCounts: { LOW: 0, MEDIUM: 0, HIGH: 0, URGENT: 2 },
      overdueCount: 1,
      completedLast7Days: 3,
      openIssueCount: 5,
      needsAttention: [task],
      recentActivity: [activity],
    });
  });

  it('builds the employee dashboard', async () => {
    const service = await createService(
      scriptedDb(
        [[{ status: TaskStatus.COMPLETED, count: 2 }], [task], [activity]],
        [1, 2, 3],
      ),
    );

    await expect(service.employee(employee, '360')).resolves.toEqual({
      statusCounts: { PENDING: 0, IN_PROGRESS: 0, COMPLETED: 2, CANCELLED: 0 },
      overdueCount: 1,
      completedLast7Days: 2,
      dueTodayCount: 3,
      nextDeadlines: [task],
      recentActivity: [activity],
    });
  });

  it('rejects a bad utcOffset with a 400 before querying', async () => {
    const db = scriptedDb([], []);
    const service = await createService(db);

    await expect(service.employee(employee, 'abc')).rejects.toThrow(
      BadRequestException,
    );
    expect(db.select).not.toHaveBeenCalled();
    expect(db.$count).not.toHaveBeenCalled();
  });
});
