import { BadRequestException } from '@nestjs/common';
import { createValidationPipe } from '../../common/validation-pipe.js';
import { RegisterDto } from './register.dto.js';

/** Runs a body through the app's ValidationPipe, as POST /auth/register would. */
const check = (body: object) =>
  createValidationPipe().transform(body, {
    type: 'body',
    metatype: RegisterDto,
  }) as Promise<RegisterDto>;

const valid = {
  name: 'Rahim Uddin',
  email: 'rahim@fieldops.test',
  password: 'long enough',
};

describe('RegisterDto', () => {
  it('trims the name and lowercases the email', async () => {
    expect(
      await check({
        ...valid,
        name: ' Rahim ',
        email: ' Rahim@FieldOps.test ',
      }),
    ).toMatchObject({ name: 'Rahim', email: 'rahim@fieldops.test' });
  });

  it.each([
    ['a short password', { password: '1234567' }],
    // 25 characters, but 75 bytes.
    ['a password over 72 bytes', { password: '€'.repeat(25) }],
    ['a bad email', { email: 'rahim' }],
    ['choosing a role', { role: 'MANAGER' }],
  ])('rejects %s', async (_, change) => {
    await expect(check({ ...valid, ...change })).rejects.toThrow(
      BadRequestException,
    );
  });
});
