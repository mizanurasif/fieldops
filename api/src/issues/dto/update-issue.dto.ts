import {
  IntersectionType,
  OmitType,
  PartialType,
  PickType,
} from '@nestjs/mapped-types';
import { IsIn, ValidateIf } from 'class-validator';
import { IssueStatus } from '../entities/issue.entity.js';
import { CreateIssueDto } from './create-issue.dto.js';

/** The statuses an issue can be moved to. OPEN is only the starting state. */
const NEXT_STATUSES = [IssueStatus.ACKNOWLEDGED, IssueStatus.RESOLVED];

/**
 * Body of PATCH /issues/:id: any create field except the reporter, plus the
 * status. Only the fields that are sent change.
 * Only a manager may send `status`. When it becomes RESOLVED, the server sets
 * resolvedAt and takes resolvedById from the logged-in user, never from the body.
 */
export class UpdateIssueDto extends IntersectionType(
  // skipNullProperties: false = a field may be left out, but a required one
  // can't be null (that would be a database error, so a 500).
  PartialType(
    OmitType(CreateIssueDto, ['reportedById', 'lat', 'lng'] as const),
    {
      skipNullProperties: false,
    },
  ),
  // Already optional. Kept out of PartialType, which would allow lat without lng.
  PickType(CreateIssueDto, ['lat', 'lng'] as const),
) {
  @ValidateIf((_, value) => value !== undefined)
  @IsIn(NEXT_STATUSES)
  status?: IssueStatus;
}
