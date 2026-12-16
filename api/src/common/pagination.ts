import { BadRequestException } from '@nestjs/common';

export const MAX_LIMIT = 50;
const DEFAULT_LIMIT = 20;

/** The shape of every list response (plan: "Shared conventions"). */
export interface Paginated<T> {
  data: T[];
  meta: { page: number; limit: number; total: number; totalPages: number };
}

export interface PageParams {
  page: number;
  limit: number;
  /** Rows to skip: pass to the query's `.offset()`, with `limit` to `.limit()`. */
  offset: number;
}

/** Reads `?page=&limit=`. limit is capped at 50. */
export function parsePage(page?: string, limit?: string): PageParams {
  const p = page === undefined ? 1 : Number(page);
  const l = limit === undefined ? DEFAULT_LIMIT : Number(limit);
  if (!Number.isInteger(p) || p < 1) {
    throw new BadRequestException('page must be a positive integer');
  }
  if (!Number.isInteger(l) || l < 1) {
    throw new BadRequestException('limit must be a positive integer');
  }
  const capped = Math.min(l, MAX_LIMIT);
  return { page: p, limit: capped, offset: (p - 1) * capped };
}

export function paginated<T>(
  data: T[],
  total: number,
  { page, limit }: PageParams,
): Paginated<T> {
  return {
    data,
    meta: { page, limit, total, totalPages: Math.ceil(total / limit) },
  };
}

/** Reads a comma list like `?status=PENDING,IN_PROGRESS` and checks every value. */
export function parseEnumList<T extends string>(
  name: string,
  raw: string | undefined,
  allowed: Record<string, T>,
): T[] | undefined {
  if (!raw) return undefined;
  const values = raw.split(',').map((v) => v.trim());
  const valid = new Set<string>(Object.values(allowed));
  const bad = values.filter((v) => !valid.has(v));
  if (bad.length > 0) {
    throw new BadRequestException(
      `${name} has invalid value(s): ${bad.join(', ')}`,
    );
  }
  return values as T[];
}

export interface SortParams<F extends string> {
  field: F;
  direction: 'asc' | 'desc';
}

/** Reads `?sort=field:asc|desc`. Only the listed fields are allowed. */
export function parseSort<F extends string>(
  raw: string | undefined,
  allowed: readonly F[],
  fallback: SortParams<F>,
): SortParams<F> {
  if (!raw) return fallback;
  const [field, direction = 'asc'] = raw.split(':');
  if (
    !allowed.includes(field as F) ||
    (direction !== 'asc' && direction !== 'desc')
  ) {
    throw new BadRequestException(
      `sort must be one of ${allowed.join(', ')} with :asc or :desc`,
    );
  }
  return { field: field as F, direction };
}
/** A string that has passed the UUID check in parseUuid. */
export type Uuid = string & { readonly __brand: 'Uuid' };

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
export function isUuid(value: string): value is Uuid {
  return UUID_RE.test(value);
}
/** Reads an id such as `?assigneeId=...`. Rejects non-UUIDs with a 400, not a database error. */
export function parseUuid(
  name: string,
  raw: string | undefined,
): Uuid | undefined {
  if (!raw) return undefined;
  if (!isUuid(raw)) throw new BadRequestException(`${name} must be a UUID`);
  return raw; // narrowed to Uuid by the type guard, so no cast is needed
}

/** Escapes `%`, `_` and `\` so user text matches literally inside ILIKE. */
export function escapeLike(text: string): string {
  return text.replace(/[\\%_]/g, '\\$&');
}

/** Reads an ISO 8601 date such as `?dueBefore=2026-12-31T00:00:00Z`. */
export function parseDate(
  name: string,
  raw: string | undefined,
): Date | undefined {
  if (!raw) return undefined;
  const date = new Date(raw);
  if (Number.isNaN(date.getTime())) {
    throw new BadRequestException(`${name} must be an ISO 8601 date`);
  }
  return date;
}
