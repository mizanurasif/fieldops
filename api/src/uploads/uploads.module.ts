import { Module } from '@nestjs/common';
import { IssuesModule } from '../issues/issues.module.js';
import { TasksModule } from '../tasks/tasks.module.js';
import { UploadsController } from './uploads.controller.js';
import { UploadsService } from './uploads.service.js';

@Module({
  imports: [IssuesModule, TasksModule],
  controllers: [UploadsController],
  providers: [UploadsService],
})
export class UploadsModule {}
