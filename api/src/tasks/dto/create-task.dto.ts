import { Type } from 'class-transformer';
import {
  IsDate,
  IsEnum,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  Length,
  Max,
  MaxLength,
  Min,
  ValidateIf,
} from 'class-validator';
import { Priority } from '../entities/task.entity.js';

/** Coordinates are optional, but if one is sent the other must be too. */
const hasCoordinates = (dto: CreateTaskDto) =>
  dto.lat != null || dto.lng != null;

/**
 * Body of POST /tasks (manager only). The server sets everything else:
 * id, status (always PENDING), completedAt, createdAt and updatedAt.
 */
export class CreateTaskDto {
  @IsString()
  @Length(3, 50)
  title: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  description?: string | null;

  /** Defaults to MEDIUM when left out. */
  @IsOptional()
  @IsEnum(Priority)
  priority?: Priority;

  /** ISO 8601 string from the app, e.g. "2026-12-20T09:00:00Z". */
  @Type(() => Date)
  @IsDate()
  dueAt: Date;

  /** Human-readable place, e.g. "Pump station 3". */
  @IsOptional()
  @IsString()
  @MaxLength(200)
  locationName?: string | null;

  /** Latitude in decimal degrees (WGS 84), -90..90. */
  @ValidateIf(hasCoordinates)
  @IsNumber()
  @Min(-90)
  @Max(90)
  lat?: number | null;

  /** Longitude in decimal degrees (WGS 84), -180..180. */
  @ValidateIf(hasCoordinates)
  @IsNumber()
  @Min(-180)
  @Max(180)
  lng?: number | null;

  /** The employee (User id) doing the task. */
  @IsUUID()
  assigneeId: string;

  /**
   * The manager (User id) creating the task.
   * TODO(auth): remove from the body and take it from the logged-in user.
   */
  @IsUUID()
  createdById: string;
}
