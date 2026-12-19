import { Controller, Get, type INestApplication } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { JwtModule, JwtService } from '@nestjs/jwt';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import type { App } from 'supertest/types.js';
import { Role } from '../users/entities/user.entity.js';
import { CurrentUser, type AuthUser } from './current-user.decorator.js';
import { JwtAuthGuard } from './jwt-auth.guard.js';
import { Public } from './public.decorator.js';
import { Roles } from './roles.decorator.js';
import { RolesGuard } from './roles.guard.js';

@Controller()
class TestController {
  @Public()
  @Get('open')
  open() {
    return 'ok';
  }

  @Get('me')
  me(@CurrentUser() user: AuthUser) {
    return user;
  }

  @Roles(Role.MANAGER)
  @Get('managers')
  managers() {
    return 'ok';
  }
}

describe('JwtAuthGuard and RolesGuard', () => {
  let app: INestApplication<App>;
  let jwt: JwtService;

  beforeAll(async () => {
    const module = await Test.createTestingModule({
      imports: [JwtModule.register({ secret: 'test-secret' })],
      controllers: [TestController],
      providers: [
        { provide: APP_GUARD, useClass: JwtAuthGuard },
        { provide: APP_GUARD, useClass: RolesGuard },
      ],
    }).compile();
    app = module.createNestApplication();
    jwt = module.get(JwtService);
    await app.init();
  });

  afterAll(() => app.close());

  const get = (path: string, token?: string) => {
    const call = request(app.getHttpServer()).get(path);
    return token ? call.set('Authorization', `Bearer ${token}`) : call;
  };
  const tokenFor = (role: Role, options = {}) =>
    jwt.sign({ sub: 'user-1', role }, options);

  it('lets anyone open a @Public() route', async () => {
    await get('/open').expect(200);
  });

  it('answers 401 without a token', async () => {
    await get('/me').expect(401);
  });

  it.each([
    ['garbage', () => 'not-a-token'],
    ['expired', () => tokenFor(Role.MANAGER, { expiresIn: -1 })],
    [
      'signed with another secret',
      () => tokenFor(Role.MANAGER, { secret: 'attacker' }),
    ],
  ])('answers 401 for a token that is %s', async (_, token) => {
    await get('/me', token()).expect(401);
  });

  it('gives the controller the user from the token', async () => {
    await get('/me', tokenFor(Role.EMPLOYEE)).expect(200, {
      id: 'user-1',
      role: 'EMPLOYEE',
    });
  });

  it('lets only the listed roles through', async () => {
    await get('/managers', tokenFor(Role.MANAGER)).expect(200);
    await get('/managers', tokenFor(Role.EMPLOYEE)).expect(403);
  });
});
