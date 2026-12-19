import { createParamDecorator, type ExecutionContext } from '@nestjs/common';
import type { Role } from '../users/entities/user.entity.js';

/** The logged-in user, as JwtAuthGuard attaches it to the request. */
export interface AuthUser {
  id: string;
  role: Role;
}

/**
 * The logged-in user in a controller method: `@CurrentUser() user: AuthUser`.
 * Always set, except on @Public() routes.
 */
export const CurrentUser = createParamDecorator(
  (_data: unknown, context: ExecutionContext): AuthUser | undefined =>
    context.switchToHttp().getRequest<{ user?: AuthUser }>().user,
);
