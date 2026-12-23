import {
  formatDealValue,
  normalizeDealDate,
  formatDealDate,
  formatDealDateTime,
  dealStageColor,
  humanizeDealAttribute,
} from '../dealFormatters';
import { STAGE_COLOR_FALLBACK } from '../constants';

describe('crm dealFormatters', () => {
  describe('formatDealValue', () => {
    it('formats a numeric value as currency', () => {
      expect(formatDealValue(1234.5, 'USD')).toContain('1,234.5');
    });

    it('treats missing values as zero', () => {
      expect(formatDealValue(null, 'USD')).toContain('0');
    });

    it('falls back to a plain number when the currency is invalid', () => {
      expect(formatDealValue(10, 'NOT-A-CURRENCY')).toBe('10.00');
    });
  });

  describe('normalizeDealDate', () => {
    it('reads epoch seconds from the API', () => {
      const date = normalizeDealDate(1704067200);
      expect(date).toBeInstanceOf(Date);
      expect(date.getUTCFullYear()).toBe(2024);
    });

    // A date-only business date is a calendar day, whatever the machine's
    // time zone (the suite is also run with TZ=America/Sao_Paulo).
    it.each([
      ['2024-01-01', 2024, 0, 1],
      ['2026-12-31', 2026, 11, 31],
      ['2026-03-01', 2026, 2, 1],
      ['2028-02-29', 2028, 1, 29],
    ])(
      'keeps the business date %s on its own day',
      (value, year, month, day) => {
        const date = normalizeDealDate(value);
        expect([date.getFullYear(), date.getMonth(), date.getDate()]).toEqual([
          year,
          month,
          day,
        ]);
      }
    );

    it('rejects a business date that does not exist', () => {
      expect(normalizeDealDate('2026-02-30')).toBeNull();
      expect(normalizeDealDate('2026-13-01')).toBeNull();
    });

    // A timestamp is an instant: it stays the same moment, and its calendar
    // day is the viewer's (2025-12-31 in Brazil for 2026-01-01T00:00Z).
    it('keeps an instant near midnight UTC as the same moment', () => {
      const newYearUtc = 1767225600; // 2026-01-01T00:00:00Z
      expect(normalizeDealDate(newYearUtc).getTime()).toBe(newYearUtc * 1000);
    });

    it('accepts ISO strings', () => {
      expect(normalizeDealDate('2024-01-01T00:00:00Z')).toBeInstanceOf(Date);
    });

    it('returns null for empty or invalid input', () => {
      expect(normalizeDealDate(null)).toBeNull();
      expect(normalizeDealDate('not-a-date')).toBeNull();
    });
  });

  describe('formatDealDate/formatDealDateTime', () => {
    it('renders a readable date and falls back to a dash', () => {
      // Midday UTC: the same calendar day from UTC-12 to UTC+11.
      expect(formatDealDate(1718452800)).toContain('2024');
      expect(formatDealDate(null)).toBe('—');
      expect(formatDealDateTime(1718452800)).toContain('2024');
      expect(formatDealDateTime(null)).toBe('—');
    });
  });

  it('formats a business date on its own day', () => {
    expect(formatDealDate('2027-01-01')).toBe(
      new Date(2027, 0, 1).toLocaleDateString(undefined, {
        year: 'numeric',
        month: 'short',
        day: 'numeric',
      })
    );
    expect(formatDealDate('2027-01-01')).toContain('2027');
  });

  describe('dealStageColor', () => {
    it('prefers the stage color and falls back otherwise', () => {
      expect(dealStageColor({ color: '#123456' })).toBe('#123456');
      expect(dealStageColor()).toBe(STAGE_COLOR_FALLBACK);
    });
  });

  describe('humanizeDealAttribute', () => {
    it('title-cases snake_case attribute keys', () => {
      expect(humanizeDealAttribute('expected_close_date')).toBe(
        'Expected Close Date'
      );
      expect(humanizeDealAttribute('')).toBe('—');
    });
  });
});
