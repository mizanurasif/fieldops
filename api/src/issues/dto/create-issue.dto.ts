import {
  IsEnum,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  Length,
  Max,
  MaxLength,
  Min,
  MinLength,
  ValidateIf,
} from 'class-validator';
import { IssueCategory, IssueSeverity } from '../entities/issue.entity.js';

/** Coordinates are optional, but if one is sent the other must be too. */
const hasCoordinates = (dto: CreateIssueDto) =>
  dto.lat != null || dto.lng != null;

/**
 * Body of POST /issues (any logged-in user). The server sets everything else:
 * id, status (always OPEN), resolvedById, resolvedAt, createdAt and updatedAt.
 * Photos and PDFs are uploaded separately as attachments.
 */
export class CreateIssueDto {
  @IsString()
  @Length(3, 50)
  title: string;

  /** Required. The report form asks for at least 10 characters. */
  @IsString()
  @MinLength(10)
  @MaxLength(2000)
  description: string;

  @IsEnum(IssueCategory)
  category: IssueCategory;

  @IsEnum(IssueSeverity)
  severity: IssueSeverity;

  /** Where the reporter was (WGS 84). Left out if location permission was denied. */
  @ValidateIf(hasCoordinates)
  @IsNumber()
  @Min(-90)
  @Max(90)
  lat?: number | null;

  @ValidateIf(hasCoordinates)
  @IsNumber()
  @Min(-180)
  @Max(180)
  lng?: number | null;

  /** Readable address from reverse geocoding; the user may have edited it. */
  @IsOptional()
  @IsString()
  @MaxLength(300)
  address?: string | null;

  /**
   * Optional link to one of the reporter's own tasks (checked in IssuesService).
   */
  @IsOptional()
  @IsUUID()
  taskId?: string | null;

  /**
   * The User reporting the issue.
   * TODO(auth): remove from the body and take it from the logged-in user.
   */
  @IsUUID()
  reportedById: string;
}
