import { OmitType, PartialType } from '@nestjs/mapped-types';
import { CreateTaskDto } from './create-task.dto.js';

/**
 * Body of PATCH /tasks/:id (manager only): any create field except the creator.
 * PartialType keeps every validation rule and makes each field optional.
 * Status changes go through PATCH /tasks/:id/status instead.
 */
export class UpdateTaskDto extends PartialType(
  OmitType(CreateTaskDto, ['createdById'] as const),
) {}
