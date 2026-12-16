import { BadRequestException, type ArgumentMetadata } from '@nestjs/common';
import { createValidationPipe } from '../../common/validation-pipe.js';
import { Priority } from '../entities/task.entity.js';
import { CreateTaskDto } from './create-task.dto.js';
import { UpdateTaskDto } from './update-task.dto.js';

/** Runs a body through the app's ValidationPipe, as POST /tasks would. */
async function check(body: object, metatype: ArgumentMetadata['metatype']) {
  return createValidationPipe().transform(body, { type: 'body', metatype });
}

/** The 400's messages, or [] when the body is valid. */
async function errorsFor(
  body: object,
  metatype: ArgumentMetadata['metatype'] = CreateTaskDto,
) {
  try {
    await check(body, metatype);
    return [];
  } catch (error) {
    if (!(error instanceof BadRequestException)) throw error;
    return (error.getResponse() as { message: string[] }).message;
  }
}

const valid = {
  title: 'Fix water pump',
  dueAt: '2026-12-20T09:00:00Z',
  assigneeId: 'a0000000-0000-4000-8000-000000000002',
  createdById: 'a0000000-0000-4000-8000-000000000001',
};

describe('CreateTaskDto', () => {
  it('accepts the required fields and turns dueAt into a Date', async () => {
    const dto = (await check(valid, CreateTaskDto)) as CreateTaskDto;

    expect(dto).toBeInstanceOf(CreateTaskDto);
    expect(dto.dueAt).toEqual(new Date('2026-12-20T09:00:00Z'));
  });

  it('accepts every optional field', async () => {
    expect(
      await errorsFor({
        ...valid,
        description: 'Check pressure and noise.',
        priority: Priority.URGENT,
        locationName: 'North Pump Station',
        lat: 23.8069,
        lng: 90.3687,
      }),
    ).toEqual([]);
  });

  it('accepts null for the nullable fields', async () => {
    expect(
      await errorsFor({
        ...valid,
        description: null,
        locationName: null,
        lat: null,
        lng: null,
      }),
    ).toEqual([]);
  });

  it.each([
    [
      'title too short',
      { title: 'ab' },
      'title must be longer than or equal to 3 characters',
    ],
    [
      'bad priority',
      { priority: 'CRITICAL' },
      'priority must be one of the following values: LOW, MEDIUM, HIGH, URGENT',
    ],
    ['bad dueAt', { dueAt: 'tomorrow' }, 'dueAt must be a Date instance'],
    [
      'lat out of range',
      { lat: 91, lng: 90 },
      'lat must not be greater than 90',
    ],
    [
      'lat without lng',
      { lat: 23.8 },
      'lng must be a number conforming to the specified constraints',
    ],
    ['bad assigneeId', { assigneeId: '42' }, 'assigneeId must be a UUID'],
  ])('rejects %s', async (_name, change, message) => {
    expect(await errorsFor({ ...valid, ...change })).toContain(message);
  });

  it('rejects missing required fields', async () => {
    const errors = await errorsFor({});

    expect(errors).toEqual(
      expect.arrayContaining([
        expect.stringContaining('title'),
        expect.stringContaining('dueAt'),
        expect.stringContaining('assigneeId'),
        expect.stringContaining('createdById'),
      ]),
    );
  });

  it('rejects fields the server sets itself', async () => {
    expect(await errorsFor({ ...valid, status: 'COMPLETED' })).toContain(
      'property status should not exist',
    );
  });
});

describe('UpdateTaskDto', () => {
  it('accepts a partial body', async () => {
    expect(await errorsFor({ priority: Priority.HIGH }, UpdateTaskDto)).toEqual(
      [],
    );
  });

  it('still checks the fields it gets', async () => {
    expect(await errorsFor({ title: 'ab' }, UpdateTaskDto)).toContain(
      'title must be longer than or equal to 3 characters',
    );
  });

  it('does not let the creator be changed', async () => {
    expect(
      await errorsFor({ createdById: valid.createdById }, UpdateTaskDto),
    ).toContain('property createdById should not exist');
  });
});
