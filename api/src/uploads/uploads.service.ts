import { randomUUID } from 'node:crypto';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import {
  BadRequestException,
  Injectable,
  NotFoundException,
  StreamableFile,
} from '@nestjs/common';
import { InjectDrizzle } from '@nestjs/drizzle';
import { asc, eq } from 'drizzle-orm';
import type { AuthUser } from '../auth/current-user.decorator.js';
import type { Database } from '../db/database.js';
import { attachments } from '../db/schema.js';
import { IssuesService } from '../issues/issues.service.js';
import { TasksService } from '../tasks/tasks.service.js';
import type { AttachmentTargetDto } from './dto/attachment-target.dto.js';

/** The parts of Multer's file object that we use. */
export interface UploadedPhoto {
  buffer: Buffer;
  mimetype: string;
  size: number;
}

/** Reads UPLOAD_DIR, which `dotenv/config` loads from api/.env. */
function uploadDir(): string {
  const dir = process.env.UPLOAD_DIR;
  if (!dir) throw new Error('UPLOAD_DIR is not set. Add it to api/.env.');
  return resolve(dir);
}

/** What the API answers with. imagePath stays on the server. */
const attachmentColumns = {
  id: attachments.id,
  mimeType: attachments.mimeType,
  sizeBytes: attachments.sizeBytes,
  createdAt: attachments.createdAt,
};

@Injectable()
export class UploadsService {
  /** Read once at startup, so a missing setting shows up right away. */
  private readonly uploadDir = uploadDir();

  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly issues: IssuesService,
    private readonly tasks: TasksService,
  ) {}

  /** POST /uploads. Saves the file in UPLOAD_DIR and its path in the database. */
  async create(
    photo: UploadedPhoto,
    target: AttachmentTargetDto,
    user: AuthUser,
  ) {
    await this.checkAccess(target, user);

    // Renamed to a unique name, so photos never overwrite each other and the
    // sender's file name is never used as a path.
    const id = randomUUID();
    const extension = photo.mimetype === 'image/png' ? 'png' : 'jpg';
    const imagePath = resolve(this.uploadDir, `${id}.${extension}`);
    await mkdir(this.uploadDir, { recursive: true });
    await writeFile(imagePath, photo.buffer);

    const [created] = await this.db
      .insert(attachments)
      .values({
        id,
        imagePath,
        mimeType: photo.mimetype,
        sizeBytes: photo.size,
        issueId: target.issueId,
        taskId: target.taskId,
        uploadedById: user.id,
      })
      .returning(attachmentColumns);
    return created;
  }

  /** GET /uploads?issueId=… or ?taskId=…. Oldest first. */
  async findAll(target: AttachmentTargetDto, user: AuthUser) {
    await this.checkAccess(target, user);
    return this.db
      .select(attachmentColumns)
      .from(attachments)
      .where(
        target.issueId
          ? eq(attachments.issueId, target.issueId)
          : eq(attachments.taskId, target.taskId!),
      )
      .orderBy(asc(attachments.createdAt));
  }

  /** GET /uploads/:id. Answers with the photo itself, not JSON. */
  async download(id: string, user: AuthUser): Promise<StreamableFile> {
    const [attachment] = await this.db
      .select()
      .from(attachments)
      .where(eq(attachments.id, id))
      .limit(1);
    if (!attachment) throw new NotFoundException(`Photo ${id} not found`);

    await this.checkAccess(
      {
        issueId: attachment.issueId ?? undefined,
        taskId: attachment.taskId ?? undefined,
      },
      user,
    );

    // The row can outlive its file, e.g. when someone empties the folder.
    const file = await readFile(attachment.imagePath).catch(() => null);
    if (!file) throw new NotFoundException(`The file of photo ${id} is gone`);
    return new StreamableFile(file, { type: attachment.mimeType });
  }

  /**
   * Whoever may open the issue or task may see and add its photos. findOne
   * already throws 404 (doesn't exist) or 403 (not theirs).
   */
  private async checkAccess(
    { issueId, taskId }: AttachmentTargetDto,
    user: AuthUser,
  ): Promise<void> {
    if (issueId && !taskId) {
      await this.issues.findOne(issueId, user);
    } else if (taskId && !issueId) {
      await this.tasks.findOne(taskId, user);
    } else {
      throw new BadRequestException('Send either issueId or taskId');
    }
  }
}
