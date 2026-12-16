import { defineConfig } from 'vitest/config';

export default defineConfig({
  resolve: { tsconfigPaths: true },
  test: {
    globals: true,
    root: './',
    include: ['**/*.e2e-spec.ts'],
    // Loads api/.env (DATABASE_URL), as main.ts does for the real app.
    setupFiles: ['dotenv/config'],
  },
});
