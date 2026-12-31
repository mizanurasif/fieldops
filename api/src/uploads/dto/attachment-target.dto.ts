import { IsOptional, IsUUID } from 'class-validator';

/** What a photo belongs to: send either `issueId` or `taskId`, not both. */
export class AttachmentTargetDto {
  @IsOptional()
  @IsUUID()
  issueId?: string;

  @IsOptional()
  @IsUUID()
  taskId?: string;
}
