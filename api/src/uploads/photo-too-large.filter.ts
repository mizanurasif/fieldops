import {
  Catch,
  PayloadTooLargeException,
  type ArgumentsHost,
  type ExceptionFilter,
} from '@nestjs/common';
import type { Response } from 'express';

export const MAX_PHOTO_MB = 5;

/**
 * Multer stops reading a file that is over the limit and answers 413 with just
 * "File too large". This keeps the 413 but tells the user what the limit is.
 */
@Catch(PayloadTooLargeException)
export class PhotoTooLargeFilter implements ExceptionFilter {
  catch(_: PayloadTooLargeException, host: ArgumentsHost): void {
    const error = new PayloadTooLargeException(
      `The photo is too large. The maximum size is ${MAX_PHOTO_MB} MB.`,
    );
    host
      .switchToHttp()
      .getResponse<Response>()
      .status(error.getStatus())
      .json(error.getResponse());
  }
}
