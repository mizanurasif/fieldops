import {
  IsEnum,
  IsNumber,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
  ValidateIf,
} from 'class-validator';
import { TaskStatus } from '../entities/task.entity.js';

/** Coordinates are optional, but if one is sent the other must be too. */
const hasCoordinates = (dto: UpdateTaskStatusDto) =>
  dto.lat != null || dto.lng != null;

/**
 * Body of PATCH /tasks/:id/status (the assignee only). Each call adds one
 * TaskActivity row to the task's history.
 */
export class UpdateTaskStatusDto {
  @IsEnum(TaskStatus)
  status: TaskStatus;

  /** Optional note, e.g. what was done on completion. */
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  note?: string | null;

  /** Where the employee is (GPS) right now. */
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
}
