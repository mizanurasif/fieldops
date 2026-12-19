import { Controller, Get, Query } from '@nestjs/common';
import { CurrentUser, type AuthUser } from '../auth/current-user.decorator.js';
import { Roles } from '../auth/roles.decorator.js';
import { Role } from '../users/entities/user.entity.js';
import { DashboardService } from './dashboard.service.js';

/** One request per home screen, so the app doesn't need a call per card. */
@Controller('dashboard')
export class DashboardController {
  constructor(private readonly dashboardService: DashboardService) {}

  @Roles(Role.MANAGER)
  @Get('manager')
  manager() {
    return this.dashboardService.manager();
  }

  /** `?utcOffset=360` (minutes) tells the server when the user's day starts. */
  @Roles(Role.EMPLOYEE)
  @Get('employee')
  employee(
    @CurrentUser() user: AuthUser,
    @Query('utcOffset') utcOffset?: string,
  ) {
    return this.dashboardService.employee(user, utcOffset);
  }
}
