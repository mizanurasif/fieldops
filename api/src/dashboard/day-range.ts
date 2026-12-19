import { BadRequestException } from '@nestjs/common';

const MINUTE_MS = 60 * 1000;
export const DAY_MS = 24 * 60 * MINUTE_MS;

/**
 * Reads `?utcOffset=360`: how many minutes the phone's clock is ahead of UTC
 * (Dart: `DateTime.now().timeZoneOffset.inMinutes`). Default 0, which is UTC.
 */
export function parseUtcOffset(raw: string | undefined): number {
  if (!raw) return 0;
  const minutes = Number(raw);
  // Real time zones go from UTC-12:00 to UTC+14:00.
  if (!Number.isInteger(minutes) || minutes < -720 || minutes > 840) {
    throw new BadRequestException(
      'utcOffset must be whole minutes between -720 and 840',
    );
  }
  return minutes;
}

/** The user's "today": from their midnight up to, not including, the next one. */
export function dayRange(
  now: Date,
  utcOffset: number,
): { start: Date; end: Date } {
  const offsetMs = utcOffset * MINUTE_MS;
  // Shift to the user's clock, round down to midnight, then shift back to UTC.
  const start =
    Math.floor((now.getTime() + offsetMs) / DAY_MS) * DAY_MS - offsetMs;
  return { start: new Date(start), end: new Date(start + DAY_MS) };
}
