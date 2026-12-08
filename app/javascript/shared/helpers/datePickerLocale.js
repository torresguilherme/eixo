import { getMonthNames, getWeekdayNames } from './dateFnsLocale';

// Builds the `lang` object consumed by vue-datepicker-next (used by the snooze
// picker). Names come from the resolved application locale so the picker matches
// the rest of the dashboard instead of the browser default.
export const getDatePickerLocale = (locale = 'en') => {
  const weekdays = getWeekdayNames(locale, 'long');
  return {
    days: getWeekdayNames(locale, 'short'),
    months: getMonthNames(locale, 'long'),
    formatLocale: {
      months: getMonthNames(locale, 'long'),
      monthsShort: getMonthNames(locale, 'short'),
      weekdays,
      weekdaysShort: getWeekdayNames(locale, 'short'),
      weekdaysMin: getWeekdayNames(locale, 'narrow'),
      // Monday-first, matching the dashboard date picker.
      firstDayOfWeek: 1,
      firstWeekContainsDate: 1,
    },
    yearFormat: 'YYYY',
    monthFormat: 'MMMM',
    monthBeforeYear: true,
  };
};
