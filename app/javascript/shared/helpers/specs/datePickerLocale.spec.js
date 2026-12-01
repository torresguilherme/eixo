import { getDatePickerLocale } from '../datePickerLocale';

describe('getDatePickerLocale', () => {
  it('builds an English locale with Sunday-first names', () => {
    const lang = getDatePickerLocale('en');
    expect(lang.days[0]).toBe('Sun');
    expect(lang.days[1]).toBe('Mon');
    expect(lang.months[0]).toBe('January');
    expect(lang.formatLocale.monthsShort[4]).toBe('May');
    // Monday is the first column, matching the dashboard date picker.
    expect(lang.formatLocale.firstDayOfWeek).toBe(1);
  });

  it('builds a pt-BR locale with localized names', () => {
    const lang = getDatePickerLocale('pt-BR');
    expect(lang.days[1]).toMatch(/seg/i);
    expect(lang.months[0]).toMatch(/janeiro/i);
    expect(lang.formatLocale.monthsShort[0]).toMatch(/jan/i);
    expect(lang.formatLocale.firstDayOfWeek).toBe(1);
  });

  it('resolves names for an unknown locale without throwing', () => {
    const lang = getDatePickerLocale('xx-YY');
    expect(lang.months).toHaveLength(12);
    expect(lang.days).toHaveLength(7);
  });
});
