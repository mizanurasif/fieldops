import { Controller, Get, Param, ParseUUIDPipe, Query } from '@nestjs/common';
import { Roles } from '../auth/roles.decorator.js';
import { Role } from './entities/user.entity.js';
import { UsersService, type UserListQuery } from './users.service.js';

/**
 * The manager's view of the team, with emails and locations, so manager only.
 * Accounts are created by POST /auth/register.
 */
@Roles(Role.MANAGER)
@Controller('users')
export class UsersController {
  constructor(private readonly usersService: UsersService) {}

  @Get()
  findAll(@Query() query: UserListQuery) {
    return this.usersService.findAll(query);
  }

  @Get(':id')
  findOne(@Param('id', ParseUUIDPipe) id: string) {
    return this.usersService.findOne(id);
  }
}
