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
import { IssuesService, type IssueListQuery } from './issues.service.js';
import { CreateIssueDto } from './dto/create-issue.dto.js';
import { UpdateIssueDto } from './dto/update-issue.dto.js';

@Controller('issues')
export class IssuesController {
  constructor(private readonly issuesService: IssuesService) {}

  @Post()
  create(
    @Body() createIssueDto: CreateIssueDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.issuesService.create(createIssueDto, user);
  }

  @Get()
  findAll(@Query() query: IssueListQuery, @CurrentUser() user: AuthUser) {
    return this.issuesService.findAll(query, user);
  }

  @Get(':id')
  findOne(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: AuthUser,
  ) {
    return this.issuesService.findOne(id, user);
  }

  @Patch(':id')
  update(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() updateIssueDto: UpdateIssueDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.issuesService.update(id, updateIssueDto, user);
  }

  @Roles(Role.MANAGER)
  @Delete(':id')
  remove(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: AuthUser,
  ) {
    return this.issuesService.remove(id, user);
  }
}
