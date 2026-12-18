import { createParamDecorator, type ExecutionContext } from '@nestjs/common';
import type { Role } from '../users/entities/user.entity.js';

/** The logged-in user, as the JWT guard will attach it to the request. */
export interface AuthUser {
  id: string;
  role: Role;
}

/**
 * The logged-in user in a controller method: `@CurrentUser() user?: AuthUser`.
 * Reads `request.user`, which only server code can set, so a client can't fake it.
 * TODO(auth): nothing sets it yet, so it is undefined until JwtAuthGuard exists.
 */
export const CurrentUser = createParamDecorator(
  (_data: unknown, context: ExecutionContext): AuthUser | undefined =>
    context.switchToHttp().getRequest<{ user?: AuthUser }>().user,
);
