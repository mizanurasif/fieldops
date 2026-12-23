import {
  IntersectionType,
  OmitType,
  PartialType,
  PickType,
} from '@nestjs/mapped-types';
import { IsIn, IsOptional, IsUUID, ValidateIf } from 'class-validator';
import { IssueStatus } from '../entities/issue.entity.js';
import { CreateIssueDto } from './create-issue.dto.js';

/** The statuses an issue can be moved to. OPEN is only the starting state. */
const NEXT_STATUSES = [IssueStatus.ACKNOWLEDGED, IssueStatus.RESOLVED];

/**
 * Body of PATCH /issues/:id: any create field, plus the status and the
 * assignee. Only the fields that are sent change.
 * Only a manager may send `status` or `assigneeId`, except that the assignee
 * may send RESOLVED. When it becomes RESOLVED, the server sets resolvedAt and
 * takes resolvedById from the logged-in user, never from the body.
 */
export class UpdateIssueDto extends IntersectionType(
  // skipNullProperties: false = a field may be left out, but a required one
  // can't be null (that would be a database error, so a 500).
  PartialType(OmitType(CreateIssueDto, ['lat', 'lng'] as const), {
    skipNullProperties: false,
  }),
  // Already optional. Kept out of PartialType, which would allow lat without lng.
  PickType(CreateIssueDto, ['lat', 'lng'] as const),
) {
  @ValidateIf((_, value) => value !== undefined)
  @IsIn(NEXT_STATUSES)
  status?: IssueStatus;

  /** Who has to fix the issue: any active user. Null removes the assignee. */
  @IsOptional()
  @IsUUID()
  assigneeId?: string | null;
}
