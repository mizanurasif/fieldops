import {
  Injectable,
  UnauthorizedException,
  type CanActivate,
  type ExecutionContext,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { JwtService } from '@nestjs/jwt';
import type { Request } from 'express';
import type { Role } from '../users/entities/user.entity.js';
import type { AuthUser } from './current-user.decorator.js';
import { IS_PUBLIC } from './public.decorator.js';

/** What an access token contains. `sub` (subject) is the JWT name for the user id. */
export interface AccessTokenPayload {
  sub: string;
  role: Role;
}

/**
 * Runs before every route: reads `Authorization: Bearer <access token>`, checks
 * its signature and expiry, and sets `request.user`. 401 otherwise.
 */
@Injectable()
export class JwtAuthGuard implements CanActivate {
  constructor(
    private readonly jwt: JwtService,
    private readonly reflector: Reflector,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const isPublic = this.reflector.getAllAndOverride<boolean | undefined>(
      IS_PUBLIC,
      [context.getHandler(), context.getClass()],
    );
    if (isPublic) return true;

    const request = context
      .switchToHttp()
      .getRequest<Request & { user?: AuthUser }>();
    const [type, token] = request.headers.authorization?.split(' ') ?? [];
    if (type !== 'Bearer' || !token) {
      throw new UnauthorizedException('Log in first');
    }

    try {
      const { sub, role } =
        await this.jwt.verifyAsync<AccessTokenPayload>(token);
      request.user = { id: sub, role };
    } catch {
      throw new UnauthorizedException('Invalid or expired access token');
    }
    return true;
  }
}
