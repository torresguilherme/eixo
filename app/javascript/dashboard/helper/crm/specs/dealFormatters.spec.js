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
      expect(formatDealDate(1704067200)).toContain('2024');
      expect(formatDealDate(null)).toBe('—');
      expect(formatDealDateTime(1704067200)).toContain('2024');
      expect(formatDealDateTime(null)).toBe('—');
    });

    it('renders localized month names for pt-BR', () => {
      expect(formatDealDate(1704067200, 'pt-BR')).toMatch(/jan/i);
      expect(formatDealDateTime(1704067200, 'pt-BR')).toMatch(/jan/i);
    });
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
