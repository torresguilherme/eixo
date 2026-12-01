import { pt, ptBR } from 'date-fns/locale';

// Maps a resolved BCP 47 application locale to the matching date-fns locale.
// Locales without an entry fall back to date-fns' default (English).
const DATE_FNS_LOCALES = {
  'pt-BR': ptBR,
  pt,
};

export const getDateFnsLocale = resolvedLocale =>
  DATE_FNS_LOCALES[resolvedLocale] || undefined;

const range = length => Array.from({ length }, (_, index) => index);

// Localized month names, Sunday-first, using Intl so every bundled locale works.
export const getMonthNames = (locale, width = 'long') =>
  range(12).map(monthIndex =>
    new Intl.DateTimeFormat(locale, { month: width }).format(
      new Date(2020, monthIndex, 1)
    )
  );

// Localized weekday names, Sunday-first. 2020-03-01 is a Sunday.
export const getWeekdayNames = (locale, width = 'short') =>
  range(7).map(dayOffset =>
    new Intl.DateTimeFormat(locale, { weekday: width }).format(
      new Date(2020, 2, 1 + dayOffset)
    )
  );
