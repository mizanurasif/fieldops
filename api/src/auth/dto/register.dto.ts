import { Transform } from 'class-transformer';
import {
  IsByteLength,
  IsEmail,
  IsString,
  Length,
  MinLength,
} from 'class-validator';
import { NormalizeEmail } from './login.dto.js';

/**
 * Body of POST /auth/register. There is no `role`: this always creates an
 * EMPLOYEE. Managers come from the seed script.
 */
export class RegisterDto {
  @Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? value.trim() : value,
  )
  @IsString()
  @Length(2, 50)
  name: string;

  @NormalizeEmail()
  @IsEmail()
  email: string;

  /** At most 72 bytes, because bcrypt ignores everything after that. */
  @IsString()
  @MinLength(8)
  @IsByteLength(0, 72)
  password: string;
}
