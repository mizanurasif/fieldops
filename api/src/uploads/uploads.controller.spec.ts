import { mkdtemp, readdir, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { ForbiddenException, type INestApplication } from '@nestjs/common';
import { getDrizzleToken } from '@nestjs/drizzle';
import { Test } from '@nestjs/testing';
import type { NextFunction, Request, Response } from 'express';
import request from 'supertest';
import type { App } from 'supertest/types.js';
import { createValidationPipe } from '../common/validation-pipe.js';
import { IssuesService } from '../issues/issues.service.js';
import { TasksService } from '../tasks/tasks.service.js';
import { Role } from '../users/entities/user.entity.js';
import { UploadsController } from './uploads.controller.js';
import { UploadsService } from './uploads.service.js';

const ISSUE_ID = '11111111-1111-4111-8111-111111111111';
const USER_ID = '22222222-2222-4222-8222-222222222222';
const MB = 1024 * 1024;

const PNG = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  'base64',
);
/** A PNG of exactly `size` bytes: only the first bytes decide the type. */
const pngOf = (size: number) => Buffer.concat([PNG], size);

describe('POST /uploads', () => {
  let app: INestApplication<App>;
  let dir: string;
  const findIssue = vi.fn();
  /** The rows the service inserted. */
  let rows: Record<string, unknown>[];

  beforeEach(async () => {
    dir = await mkdtemp(join(tmpdir(), 'fieldops-uploads-'));
    vi.stubEnv('UPLOAD_DIR', dir);
    findIssue.mockReset().mockResolvedValue({ id: ISSUE_ID });
    rows = [];

    const db = {
      insert: () => ({
        values: (row: Record<string, unknown>) => ({
          returning: () => {
            rows.push(row);
            return Promise.resolve([{ id: row.id }]);
          },
        }),
      }),
    };
    const module = await Test.createTestingModule({
      controllers: [UploadsController],
      providers: [
        UploadsService,
        { provide: getDrizzleToken(), useValue: db },
        { provide: IssuesService, useValue: { findOne: findIssue } },
        { provide: TasksService, useValue: {} },
      ],
    }).compile();

    app = module.createNestApplication();
    app.useGlobalPipes(createValidationPipe());
    // Stands in for JwtAuthGuard.
    app.use((req: Request, _: Response, next: NextFunction) => {
      Object.assign(req, { user: { id: USER_ID, role: Role.EMPLOYEE } });
      next();
    });
    await app.init();
  });

  afterEach(async () => {
    await app.close();
    vi.unstubAllEnvs();
    await rm(dir, { recursive: true });
  });

  const upload = (file: Buffer, name = 'my photo.jpg') =>
    request(app.getHttpServer())
      .post('/uploads')
      .field('issueId', ISSUE_ID)
      .attach('file', file, name);

  it('renames the photo, saves it in UPLOAD_DIR and stores its path', async () => {
    await upload(PNG).expect(201);

    const [name] = await readdir(dir);
    // .png although it was sent as .jpg: the content decides.
    expect(name).toMatch(/^[0-9a-f-]{36}\.png$/);
    expect(await readFile(join(dir, name))).toEqual(PNG);
    expect(rows).toEqual([
      expect.objectContaining({
        imagePath: join(dir, name),
        mimeType: 'image/png',
        sizeBytes: PNG.length,
        issueId: ISSUE_ID,
        uploadedById: USER_ID,
      }),
    ]);
  });

  it('accepts a photo of exactly 5 MB', async () => {
    await upload(pngOf(5 * MB)).expect(201);
  });

  it('answers 413 with a clear message over 5 MB, and saves nothing', async () => {
    await upload(pngOf(5 * MB + 1)).expect(413, {
      message: 'The photo is too large. The maximum size is 5 MB.',
      error: 'Payload Too Large',
      statusCode: 413,
    });
    expect(await readdir(dir)).toEqual([]);
    expect(rows).toEqual([]);
  });

  it('answers 400 for a file that only claims to be a photo', async () => {
    const response = await upload(Buffer.from('not a photo')).expect(400);
    expect(response.body).toMatchObject({
      message: 'Only JPEG and PNG photos are allowed',
    });
  });

  it("saves nothing for someone else's issue", async () => {
    findIssue.mockRejectedValue(new ForbiddenException());
    await upload(PNG).expect(403);
    expect(await readdir(dir)).toEqual([]);
  });
});
