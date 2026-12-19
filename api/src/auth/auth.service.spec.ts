import { ConflictException, UnauthorizedException } from '@nestjs/common';
import { getDrizzleToken } from '@nestjs/drizzle';
import { JwtModule, JwtService } from '@nestjs/jwt';
import { Test, TestingModule } from '@nestjs/testing';
import bcrypt from 'bcrypt';
import { Role } from '../users/entities/user.entity.js';
import { AuthService } from './auth.service.js';

/**
 * A stand-in database. Each query (select, insert or update) resolves to the
 * next entry of `results`, in the order the service starts them. `calls`
 * records every builder call.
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
        'where',
        'limit',
        'values',
        'set',
        'onConflictDoNothing',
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
  };
  /** The object given to the nth .values() call. */
  const inserted = (n: number) =>
    calls.filter((c) => c.method === 'values')[n].args[0] as Record<
      string,
      unknown
    >;
  return { db, inserted };
}

const PASSWORD = 'correct horse';
const passwordHash = bcrypt.hashSync(PASSWORD, 4); // low cost keeps the test fast
const user = {
  id: '22222222-2222-4222-8222-222222222222',
  name: 'Rahim Uddin',
  email: 'rahim@fieldops.test',
  role: Role.EMPLOYEE,
  isActive: true,
};

async function setUp(db: unknown) {
  const module: TestingModule = await Test.createTestingModule({
    imports: [JwtModule.register({ secret: 'test-secret' })],
    providers: [AuthService, { provide: getDrizzleToken(), useValue: db }],
  }).compile();
  return { service: module.get(AuthService), jwt: module.get(JwtService) };
}

describe('AuthService.register', () => {
  it('stores a bcrypt hash, never the password, and logs the user in', async () => {
    const { db, inserted } = scriptedDb([user], []);
    const { service } = await setUp(db);

    const session = await service.register({
      name: user.name,
      email: user.email,
      password: PASSWORD,
    });

    const saved = inserted(0);
    expect(saved).toEqual({
      name: user.name,
      email: user.email,
      passwordHash: expect.stringMatching(/^\$2b\$12\$/),
    });
    expect(await bcrypt.compare(PASSWORD, saved.passwordHash as string)).toBe(
      true,
    );
    expect(session.user).toEqual(user);
  });

  it('answers 409 when the email is taken', async () => {
    const { db } = scriptedDb([]);
    const { service } = await setUp(db);

    await expect(
      service.register({
        name: user.name,
        email: user.email,
        password: PASSWORD,
      }),
    ).rejects.toThrow(ConflictException);
  });
});

describe('AuthService.login', () => {
  it('answers with both tokens and the user without the password hash', async () => {
    const { db, inserted } = scriptedDb([{ ...user, passwordHash }], []);
    const { service, jwt } = await setUp(db);

    const session = await service.login({
      email: user.email,
      password: PASSWORD,
    });

    expect(session.user).toEqual(user);
    expect(jwt.verify(session.accessToken)).toMatchObject({
      sub: user.id,
      role: Role.EMPLOYEE,
    });
    // Only the hash of the refresh token is stored.
    expect(session.refreshToken).not.toBe('');
    expect(JSON.stringify(inserted(0))).not.toContain(session.refreshToken);
  });

  it.each([
    ['a wrong password', [{ ...user, passwordHash }], 'wrong'],
    ['an unknown email', [], PASSWORD],
  ])('gives the same 401 for %s', async (_, rows, password) => {
    const { db } = scriptedDb(rows);
    const { service } = await setUp(db);

    await expect(
      service.login({ email: user.email, password }),
    ).rejects.toThrow(new UnauthorizedException('Wrong email or password'));
  });

  it('refuses a deactivated account', async () => {
    const { db } = scriptedDb([{ ...user, isActive: false, passwordHash }]);
    const { service } = await setUp(db);

    await expect(
      service.login({ email: user.email, password: PASSWORD }),
    ).rejects.toThrow(new UnauthorizedException('This account is deactivated'));
  });
});

describe('AuthService.refresh', () => {
  it('answers with a new refresh token', async () => {
    // Queries in order: revoke the old token, load the user, save the new one.
    const { db } = scriptedDb([{ userId: user.id }], [user], []);
    const { service } = await setUp(db);

    const pair = await service.refresh('old-token');

    expect(pair.refreshToken).not.toBe('old-token');
    expect(Object.keys(pair).sort()).toEqual(['accessToken', 'refreshToken']);
  });

  it('revokes every token of the user when a used one comes back', async () => {
    const { db } = scriptedDb([], [{ userId: user.id }], []);
    const { service } = await setUp(db);

    await expect(service.refresh('used-token')).rejects.toThrow(
      UnauthorizedException,
    );
    expect(db.update).toHaveBeenCalledTimes(2);
  });

  it('only answers 401 for an unknown token', async () => {
    const { db } = scriptedDb([], []);
    const { service } = await setUp(db);

    await expect(service.refresh('made-up')).rejects.toThrow(
      UnauthorizedException,
    );
    expect(db.update).toHaveBeenCalledTimes(1);
  });
});
