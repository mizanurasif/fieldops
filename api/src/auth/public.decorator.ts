import { SetMetadata } from '@nestjs/common';

export const IS_PUBLIC = 'isPublic';

/** Opens a route (or a whole controller) to everyone. All others need a login. */
export const Public = () => SetMetadata(IS_PUBLIC, true);
