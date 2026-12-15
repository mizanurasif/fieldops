/**
 * Helpers for demo data.
 *
 * Dates are relative to the moment the file is loaded, so the demo always has
 * overdue, due-today and upcoming tasks no matter when you run it.
 */
const loadedAt = Date.now();

/** A date `hours` from now. Use a negative number for the past. */
export function hoursFromNow(hours: number): Date {
  return new Date(loadedAt + hours * 60 * 60 * 1000);
}

/**
 * A fixed, valid UUID that is easy to read, e.g. demoId('b', 3) →
 * 'b0000000-0000-4000-8000-000000000003'.
 * Prefixes: 'a' = user, 'b' = task, 'c' = task activity, 'd' = issue.
 */
export function demoId(prefix: 'a' | 'b' | 'c' | 'd', n: number): string {
  return `${prefix}0000000-0000-4000-8000-${String(n).padStart(12, '0')}`;
}
