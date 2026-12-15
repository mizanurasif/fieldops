import { Injectable } from '@nestjs/common';
import { CreateIssueDto } from './dto/create-issue.dto.js';
import { UpdateIssueDto } from './dto/update-issue.dto.js';
import { demoIssues } from '../demo/demo-issues.js';

@Injectable()
export class IssuesService {
  create(createIssueDto: CreateIssueDto) {
    return 'This action adds a new issue';
  }

  findAll() {
    return demoIssues ;
  }

  findOne(id: number) {
    return `This action returns a #${id} issue`;
  }

  update(id: number, updateIssueDto: UpdateIssueDto) {
    return `This action updates a #${id} issue`;
  }

  remove(id: number) {
    return `This action removes a #${id} issue`;
  }
}
