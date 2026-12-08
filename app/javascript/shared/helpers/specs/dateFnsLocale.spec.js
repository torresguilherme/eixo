import {
  getDateFnsLocale,
  getMonthNames,
  getWeekdayNames,
} from '../dateFnsLocale';

describe('dateFnsLocale', () => {
  describe('getDateFnsLocale', () => {
    it('returns the Brazilian Portuguese locale for pt-BR', () => {
      expect(getDateFnsLocale('pt-BR')?.code).toBe('pt-BR');
    });

    it('returns the Portuguese locale for pt', () => {
      expect(getDateFnsLocale('pt')?.code).toBe('pt');
    });

    it('falls back to the date-fns default for English', () => {
      expect(getDateFnsLocale('en')).toBeUndefined();
      expect(getDateFnsLocale('en-US')).toBeUndefined();
    });

    it('falls back for unknown locales', () => {
      expect(getDateFnsLocale('xx-YY')).toBeUndefined();
    });
  });

  describe('getMonthNames', () => {
    it('returns the English long month names by default', () => {
      const months = getMonthNames('en');
      expect(months).toHaveLength(12);
      expect(months[0]).toBe('January');
      expect(months[4]).toBe('May');
    });

    it('returns the pt-BR long month names', () => {
      const months = getMonthNames('pt-BR');
      expect(months).toHaveLength(12);
      expect(months[0]).toMatch(/janeiro/i);
      expect(months[4]).toMatch(/maio/i);
    });
  });

  describe('getWeekdayNames', () => {
    it('returns Sunday-first English weekday names', () => {
      const weekdays = getWeekdayNames('en', 'long');
      expect(weekdays).toHaveLength(7);
      expect(weekdays[0]).toBe('Sunday');
      expect(weekdays[1]).toBe('Monday');
    });

    it('returns the pt-BR narrow weekday initials', () => {
      const weekdays = getWeekdayNames('pt-BR', 'narrow');
      expect(weekdays).toHaveLength(7);
      // Sunday, Monday, ... in the Brazilian Portuguese calendar order.
      expect(weekdays[0]).toMatch(/^D$/i);
      expect(weekdays[1]).toMatch(/^S$/i);
    });
  });
});
