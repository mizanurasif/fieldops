import { Transform } from 'class-transformer';
import { IsEmail, IsNotEmpty, IsString } from 'class-validator';

/** Emails are stored in lowercase, so " Rahim@X.com " and "rahim@x.com" match. */
export const NormalizeEmail = () =>
  Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? value.trim().toLowerCase() : value,
  );

/** Body of POST /auth/login. */
export class LoginDto {
  @NormalizeEmail()
  @IsEmail()
  email: string;

  /** No length rule here: a wrong password should say "wrong", not "too short". */
  @IsString()
  @IsNotEmpty()
  password: string;
}
