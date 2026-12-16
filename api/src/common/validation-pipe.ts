import { ValidationPipe } from '@nestjs/common';

/**
 * Checks every @Body() against its DTO's class-validator rules and answers
 * 400 with a list of messages when something is wrong.
 */
export function createValidationPipe() {
  return new ValidationPipe({
    whitelist: true, // strip fields the DTO doesn't declare…
    forbidNonWhitelisted: true, // …and answer 400 when there are any
    transform: true, // give handlers a real DTO instance (dueAt as a Date)
  });
}
