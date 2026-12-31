import {
  Body,
  Controller,
  FileTypeValidator,
  Get,
  Param,
  ParseFilePipe,
  ParseUUIDPipe,
  Post,
  Query,
  UploadedFile,
  UseFilters,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { CurrentUser, type AuthUser } from '../auth/current-user.decorator.js';
import { AttachmentTargetDto } from './dto/attachment-target.dto.js';
import { MAX_PHOTO_MB, PhotoTooLargeFilter } from './photo-too-large.filter.js';
import { UploadsService, type UploadedPhoto } from './uploads.service.js';

/** Looks at the file's first bytes, so a renamed .exe is still rejected. */
const photoPipe = new ParseFilePipe({
  validators: [
    new FileTypeValidator({
      fileType: /^image\/(jpeg|png)$/,
      overrideMimeType: true, // Save the real type, not what the sender claims.
      errorMessage: 'Only JPEG and PNG photos are allowed',
    }),
  ],
});

@Controller('uploads')
export class UploadsController {
  constructor(private readonly uploadsService: UploadsService) {}

  /**
   * Multipart form: the photo in `file`, plus `issueId` or `taskId`.
   * 413 when the photo is over the limit, 400 when it isn't a JPEG or PNG.
   */
  @Post()
  @UseFilters(PhotoTooLargeFilter)
  @UseInterceptors(
    FileInterceptor('file', {
      limits: { fileSize: MAX_PHOTO_MB * 1024 * 1024 },
    }),
  )
  create(
    @UploadedFile(photoPipe) photo: UploadedPhoto,
    @Body() target: AttachmentTargetDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.uploadsService.create(photo, target, user);
  }

  @Get()
  findAll(@Query() target: AttachmentTargetDto, @CurrentUser() user: AuthUser) {
    return this.uploadsService.findAll(target, user);
  }

  @Get(':id')
  download(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: AuthUser,
  ) {
    return this.uploadsService.download(id, user);
  }
}
