import { SetMetadata } from '@nestjs/common';
import type { Role } from '../users/entities/user.entity.js';

export const ROLES = 'roles';

/** Limits a route (or a whole controller) to these roles; others get a 403. */
export const Roles = (...roles: Role[]) => SetMetadata(ROLES, roles);
