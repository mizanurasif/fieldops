import { BadRequestException, type ArgumentMetadata } from '@nestjs/common';
import { createValidationPipe } from '../../common/validation-pipe.js';
import {
  IssueCategory,
  IssueSeverity,
  IssueStatus,
} from '../entities/issue.entity.js';
import { CreateIssueDto } from './create-issue.dto.js';
import { UpdateIssueDto } from './update-issue.dto.js';

/** The 400's messages, or [] when the body passes the app's ValidationPipe. */
async function errorsFor(
  body: object,
  metatype: ArgumentMetadata['metatype'] = CreateIssueDto,
) {
  try {
    await createValidationPipe().transform(body, { type: 'body', metatype });
    return [];
  } catch (error) {
    if (!(error instanceof BadRequestException)) throw error;
    return (error.getResponse() as { message: string[] }).message;
  }
}

const valid = {
  title: 'Broken gate',
  description: 'The site gate lock is jammed shut.',
  category: IssueCategory.ACCESS,
  severity: IssueSeverity.MEDIUM,
};

describe('CreateIssueDto', () => {
  it('accepts the required fields', async () => {
    expect(await errorsFor(valid)).toEqual([]);
  });

  it('accepts every optional field', async () => {
    expect(
      await errorsFor({
        ...valid,
        lat: 23.8069,
        lng: 90.3687,
        address: 'Road 7, Mirpur 10',
        taskId: 'b0000000-0000-4000-8000-000000000001',
      }),
    ).toEqual([]);
  });

  it('accepts null for the nullable fields', async () => {
    expect(
      await errorsFor({
        ...valid,
        lat: null,
        lng: null,
        address: null,
        taskId: null,
      }),
    ).toEqual([]);
  });

  it.each([
    [
      'a short description',
      { description: 'Broken' },
      'description must be longer than or equal to 10 characters',
    ],
    [
      'a bad category',
      { category: 'WEATHER' },
      'category must be one of the following values: SAFETY, EQUIPMENT, ACCESS, CUSTOMER, OTHER',
    ],
    [
      'a bad severity',
      { severity: 'URGENT' },
      'severity must be one of the following values: LOW, MEDIUM, HIGH',
    ],
    [
      'lat without lng',
      { lat: 23.8 },
      'lng must be a number conforming to the specified constraints',
    ],
    ['a bad taskId', { taskId: '42' }, 'taskId must be a UUID'],
  ])('rejects %s', async (_name, change, message) => {
    expect(await errorsFor({ ...valid, ...change })).toContain(message);
  });

  it('rejects missing required fields', async () => {
    expect(await errorsFor({})).toEqual(
      expect.arrayContaining(
        ['title', 'description', 'category', 'severity'].map((field) =>
          expect.stringContaining(field),
        ),
      ),
    );
  });

  it.each(['status', 'reportedById'])(
    'rejects %s, which the server sets itself',
    async (field) => {
      expect(await errorsFor({ ...valid, [field]: 'x' })).toContain(
        `property ${field} should not exist`,
      );
    },
  );
});

describe('UpdateIssueDto', () => {
  it.each([IssueStatus.ACKNOWLEDGED, IssueStatus.RESOLVED])(
    'accepts %s',
    async (status) => {
      expect(await errorsFor({ status }, UpdateIssueDto)).toEqual([]);
    },
  );

  it('rejects moving an issue back to OPEN', async () => {
    expect(
      await errorsFor({ status: IssueStatus.OPEN }, UpdateIssueDto),
    ).toContain(
      'status must be one of the following values: ACKNOWLEDGED, RESOLVED',
    );
  });

  it.each([
    ['nothing', {}],
    ['one field', { title: 'Gate still broken' }],
    [
      'fields and a status together',
      { severity: IssueSeverity.HIGH, status: IssueStatus.ACKNOWLEDGED },
    ],
    ['new coordinates', { lat: 23.8069, lng: 90.3687 }],
    [
      'null for the nullable fields',
      { lat: null, lng: null, address: null, taskId: null },
    ],
  ])('accepts %s', async (_name, body) => {
    expect(await errorsFor(body, UpdateIssueDto)).toEqual([]);
  });

  it.each([
    [
      'a short description',
      { description: 'Broken' },
      'description must be longer than or equal to 10 characters',
    ],
    ['a null title', { title: null }, 'title must be a string'],
    [
      'a null status',
      { status: null },
      'status must be one of the following values: ACKNOWLEDGED, RESOLVED',
    ],
    [
      'lat without lng',
      { lat: 23.8 },
      'lng must be a number conforming to the specified constraints',
    ],
    [
      'changing the reporter',
      { reportedById: 'a0000000-0000-4000-8000-000000000002' },
      'property reportedById should not exist',
    ],
    [
      'fields the server sets itself',
      { resolvedAt: '2026-12-18T00:00:00Z' },
      'property resolvedAt should not exist',
    ],
  ])('rejects %s', async (_name, body, message) => {
    expect(await errorsFor(body, UpdateIssueDto)).toContain(message);
  });
});
