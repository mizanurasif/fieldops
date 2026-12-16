/**
 * Fills the database with the demo data from src/demo/.
 * Run with `npm run db:seed`, after `npm run db:migrate`.
 *
 * It wipes the FieldOps tables first, so running it twice gives the same result.
 * Only use it on your local development database.
 */
import 'dotenv/config';
import { drizzle } from 'drizzle-orm/node-postgres';
import { demoIssues } from '../demo/demo-issues.js';
import { demoTaskActivities, demoTasks } from '../demo/demo-tasks.js';
import { demoUsers } from '../demo/demo-users.js';
import { databaseUrl } from './database.js';
import * as schema from './schema.js';

const db = drizzle({ connection: databaseUrl(), schema, casing: 'snake_case' });

try {
  await db.transaction(async (tx) => {
    // Children first, so no foreign key is left pointing at a deleted row.
    await tx.delete(schema.issues);
    await tx.delete(schema.taskActivities);
    await tx.delete(schema.tasks);
    await tx.delete(schema.users);

    // Parents first: users → tasks → activities and issues.
    await tx.insert(schema.users).values(demoUsers);
    await tx.insert(schema.tasks).values(demoTasks);
    await tx.insert(schema.taskActivities).values(demoTaskActivities);
    await tx.insert(schema.issues).values(demoIssues);
  });

  console.log(
    `Seeded ${demoUsers.length} users, ${demoTasks.length} tasks, ` +
      `${demoTaskActivities.length} activities, ${demoIssues.length} issues.`,
  );
} finally {
  await db.$client.end();
}
