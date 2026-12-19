import { Logger } from '@nestjs/common';
import type { NextFunction, Request, Response } from 'express';
import type { AuthUser } from '../auth/current-user.decorator.js';

const logger = new Logger('HTTP');

/**
 * Logs each request once its response is sent: "GET /tasks 200 12ms user=…".
 * A middleware, so it also sees the requests that the guards reject.
 */
export function requestLogger(
  req: Request,
  res: Response,
  next: NextFunction,
): void {
  const start = Date.now();

  res.on('finish', () => {
    // Set by JwtAuthGuard, which has run by now. Missing on @Public() routes.
    const { user } = req as Request & { user?: AuthUser };
    const line = `${req.method} ${req.originalUrl} ${res.statusCode} ${Date.now() - start}ms user=${user?.id ?? '-'}`;

    if (res.statusCode >= 500) logger.error(line);
    else if (res.statusCode >= 400) logger.warn(line);
    else logger.log(line);
  });

  next();
}
