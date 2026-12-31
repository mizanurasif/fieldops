import { Module } from '@nestjs/common';
import { APP_PIPE } from '@nestjs/core';
import { createObserveModule } from '@nestjs/observe';
import { createValidationPipe } from './common/validation-pipe.js';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';
import { AuthModule } from './auth/auth.module.js';
import { TasksModule } from './tasks/tasks.module.js';
import { IssuesModule } from './issues/issues.module.js';
import { UsersModule } from './users/users.module.js';
import { DashboardModule } from './dashboard/dashboard.module.js';
import { UploadsModule } from './uploads/uploads.module.js';
import { DrizzleModule } from '@nestjs/drizzle';
import { drizzleOptions } from './db/database.js';

export const { ObserveModule, ObserveInstrument } = createObserveModule();

@Module({
  imports: [
    // Distributed tracing, auto-correlated logs, request/job metrics, error
    // telemetry, alarms, and more — out of the box. Sign up at https://observe.nestjs.com,
    // then run `npx @nestjs/observe link` to write your key pair into .env.
    ObserveModule.forRoot({
      appKey: process.env.OBSERVE_APP_KEY ?? 'YOUR_APP_KEY',
      appSecret: process.env.OBSERVE_APP_SECRET ?? 'YOUR_APP_SECRET',
      serviceId: 'fieldops',
    }),
    // The database, injectable everywhere with @InjectDrizzle().
    DrizzleModule.forRootAsync({ useFactory: drizzleOptions }),
    // Login, and the guards that protect every route not marked @Public().
    AuthModule,
    TasksModule,
    IssuesModule,
    UsersModule,
    DashboardModule,
    UploadsModule,
  ],
  controllers: [AppController],
  providers: [
    AppService,
    // Validates every request body. Registered here (not in main.ts) so
    // e2e tests, which skip main.ts, validate too.
    { provide: APP_PIPE, useFactory: createValidationPipe },
  ],
})
export class AppModule {}
