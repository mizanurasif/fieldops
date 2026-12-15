import { Module } from '@nestjs/common';
import { IssuesService } from './issues.service.js';
import { IssuesController } from './issues.controller.js';

@Module({
  controllers: [IssuesController],
  providers: [IssuesService],
})
export class IssuesModule {}
