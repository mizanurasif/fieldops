import {
  Controller,
  Get,
  Post,
  Body,
  Patch,
  Param,
  Delete,
  Query,
  ParseUUIDPipe,
} from '@nestjs/common';
import { CurrentUser, type AuthUser } from '../auth/current-user.decorator.js';
import { Roles } from '../auth/roles.decorator.js';
import { Role } from '../users/entities/user.entity.js';
import { TasksService, type TaskListQuery } from './tasks.service.js';
import { CreateTaskDto } from './dto/create-task.dto.js';
import { UpdateTaskStatusDto } from './dto/update-task-status.dto.js';
import { UpdateTaskDto } from './dto/update-task.dto.js';
import type { UUID } from 'node:crypto';

@Controller('tasks')
export class TasksController {
  constructor(private readonly tasksService: TasksService) {}

  @Roles(Role.MANAGER)
  @Post()
  create(@Body() createTaskDto: CreateTaskDto, @CurrentUser() user: AuthUser) {
    return this.tasksService.create(createTaskDto, user);
  }

  @Get()
  findAll(@Query() query: TaskListQuery, @CurrentUser() user: AuthUser) {
    return this.tasksService.findAll(query, user);
  }

  @Get(':id')
  findOne(@Param('id', ParseUUIDPipe) id: UUID, @CurrentUser() user: AuthUser) {
    return this.tasksService.findOne(id, user);
  }

  @Get(':id/activity')
  findActivity(
    @Param('id', ParseUUIDPipe) id: UUID,
    @CurrentUser() user: AuthUser,
  ) {
    return this.tasksService.findActivity(id, user);
  }

  @Roles(Role.EMPLOYEE)
  @Patch(':id/status')
  updateStatus(
    @Param('id', ParseUUIDPipe) id: UUID,
    @Body() dto: UpdateTaskStatusDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.tasksService.updateStatus(id, dto, user);
  }

  @Roles(Role.MANAGER)
  @Patch(':id')
  update(
    @Param('id', ParseUUIDPipe) id: UUID,
    @Body() updateTaskDto: UpdateTaskDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.tasksService.update(id, updateTaskDto, user);
  }

  @Roles(Role.MANAGER)
  @Delete(':id')
  remove(@Param('id', ParseUUIDPipe) id: UUID, @CurrentUser() user: AuthUser) {
    return this.tasksService.remove(id, user);
  }
}
