import { dayRange, parseUtcOffset } from './day-range.js';

describe('parseUtcOffset', () => {
  it.each([
    [undefined, 0],
    ['360', 360],
    ['-300', -300],
  ])('reads %s as %i', (raw, minutes) => {
    expect(parseUtcOffset(raw)).toBe(minutes);
  });

  it.each(['abc', '1.5', '-721', '841'])('rejects %s', (raw) => {
    expect(() => parseUtcOffset(raw)).toThrow('utcOffset must be');
  });
});

describe('dayRange', () => {
  // 20:00 UTC on the 18th is already 02:00 on the 19th in Dhaka (UTC+6).
  const now = new Date('2026-12-18T20:00:00Z');

  it.each([
    ['UTC', 0, '2026-12-18T00:00:00.000Z', '2026-12-19T00:00:00.000Z'],
    ['Dhaka', 360, '2026-12-18T18:00:00.000Z', '2026-12-19T18:00:00.000Z'],
    ['New York', -300, '2026-12-18T05:00:00.000Z', '2026-12-19T05:00:00.000Z'],
  ])('finds today in %s', (_, offset, start, end) => {
    const range = dayRange(now, offset);
    expect(range.start.toISOString()).toBe(start);
    expect(range.end.toISOString()).toBe(end);
  });
});
