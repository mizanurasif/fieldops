import { drizzle, type NodePgDatabase } from 'drizzle-orm/node-postgres';
import * as schema from './schema.js';

/**
 * The type of the injected database. Use it with `@InjectDrizzle()`:
 * `constructor(@InjectDrizzle() private readonly db: Database) {}`.
 */
export type Database = NodePgDatabase<typeof schema>;

/** Reads DATABASE_URL, which `dotenv/config` loads from api/.env. */
export function databaseUrl(): string {
  const url = process.env.DATABASE_URL;
  if (!url) throw new Error('DATABASE_URL is not set. Add it to api/.env.');
  return url;
}

/**
 * Options for `DrizzleModule.forRootAsync`. The module calls `drizzle()` with
 * them once per app (node-postgres `Pool` underneath) and closes the pool on shutdown.
 */
export function drizzleOptions() {
  return {
    drizzle,
    connection: databaseUrl(),
    schema,
    // Must match drizzle.config.ts, so queries use the same column names as migrations.
    casing: 'snake_case' as const,
  };
}
