// drizzle-kit configuration: `npm run db:generate` writes SQL migrations
// from src/db/schema.ts into drizzle/, and `npm run db:migrate` applies them.
import 'dotenv/config';
import { defineConfig } from 'drizzle-kit';

const url = process.env.DATABASE_URL;
if (!url) throw new Error('DATABASE_URL is not set. Add it to api/.env.');

export default defineConfig({
  dialect: 'postgresql',
  schema: './src/db/schema.ts',
  out: './drizzle',
  // Must match src/db/database.ts.
  casing: 'snake_case',
  dbCredentials: { url },
});
