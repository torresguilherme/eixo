import { ref } from 'vue';
import {
  format,
  isSameYear,
  isThisYear,
  isToday,
  isYesterday,
  fromUnixTime,
  differenceInDays,
} from 'date-fns';
import { ptBR } from 'date-fns/locale';

// Relative times ("3 days ago", "há 3 dias") are rendered through Intl so they
// follow the dashboard language. The locale is reactive and boots from the
// server-rendered locale, so the first paint is already localized and a
// language change re-renders every timestamp without a full reload.
const DEFAULT_RELATIVE_LOCALE = 'en';

const normalizeLocale = locale => String(locale || '').replace(/_/g, '-');

export const relativeTimeLocale = ref(
  normalizeLocale(window.chatwootConfig?.selectedLocale) ||
    DEFAULT_RELATIVE_LOCALE
);

export const setRelativeTimeLocale = locale => {
  const normalized = normalizeLocale(locale);
  if (normalized) relativeTimeLocale.value = normalized;
};

const isPortuguese = () => relativeTimeLocale.value.startsWith('pt');

const relativeTimeFormatters = new Map();

const relativeTimeFormatter = locale => {
  if (!relativeTimeFormatters.has(locale)) {
    relativeTimeFormatters.set(
      locale,
      new Intl.RelativeTimeFormat(locale, { numeric: 'always' })
    );
  }
  return relativeTimeFormatters.get(locale);
};

// Largest unit first so a distance reads as "3 days" rather than 72 hours.
const RELATIVE_TIME_UNITS = [
  { unit: 'year', seconds: 60 * 60 * 24 * 365 },
  { unit: 'month', seconds: 60 * 60 * 24 * 30 },
  { unit: 'week', seconds: 60 * 60 * 24 * 7 },
  { unit: 'day', seconds: 60 * 60 * 24 },
  { unit: 'hour', seconds: 60 * 60 },
  { unit: 'minute', seconds: 60 },
  { unit: 'second', seconds: 1 },
];

// Compact variants used where the full phrase does not fit (lists, cards).
const COMPACT_TIME_UNITS = [
  { seconds: 60 * 60 * 24 * 365, suffix: 'y' },
  { seconds: 60 * 60 * 24 * 30, suffix: 'mo' },
  { seconds: 60 * 60 * 24, suffix: 'd' },
  { seconds: 60 * 60, suffix: 'h' },
  { seconds: 60, suffix: 'm' },
];

// Callers pass US-style date-fns patterns. Portuguese reads the day before the
// month and uses a 24-hour clock, so each pattern in use maps to its pt-BR form;
// any other pattern still gets Portuguese month names.
const PT_BR_PATTERNS = {
  'h:mm a': 'HH:mm',
  'MMM d': "d 'de' MMM",
  'MMM d, yyyy': "d 'de' MMM 'de' yyyy",
  'LLL d, yyyy': "d 'de' LLL 'de' yyyy",
  'LLL d, h:mm a': "d 'de' LLL, HH:mm",
  'LLL d y, h:mm a': "d 'de' LLL 'de' y, HH:mm",
  'LLL d yyyy, h:mm a': "d 'de' LLL 'de' yyyy, HH:mm",
  'LLL d, yyyy hh:mm a': "d 'de' LLL 'de' yyyy, HH:mm",
  'MMM d, yyyy h:mm a': "d 'de' MMM 'de' yyyy, HH:mm",
  'MMM dd, yyyy hh:mm a': "dd 'de' MMM 'de' yyyy, HH:mm",
  'LLLL yyyy': "LLLL 'de' yyyy",
  'MMM d, yyyy · h:mm a': "d 'de' MMM 'de' yyyy · HH:mm",
  'EEEE, MMM d': "EEEE, d 'de' MMM",
  'h.mmaaa': 'HH:mm',
  'd MMM, h.mmaaa': "d 'de' MMM, HH:mm",
  'd MMM yyyy, h.mmaaa': "d 'de' MMM 'de' yyyy, HH:mm",
  'MMM d, yyyy HH:mm': "d 'de' MMM 'de' yyyy, HH:mm",
  'dd-MMM': 'dd/MM',
  'MMM-yyyy': 'MMM/yyyy',
  'dd MMM yyyy, h:mm a': "d 'de' MMM 'de' yyyy, HH:mm",
  "EEE, MMM d, yyyy 'at' p": "EEE, d 'de' MMM 'de' yyyy 'às' HH:mm",
};

export const formatInLocale = (date, pattern) => {
  if (!isPortuguese()) return format(date, pattern);
  return format(date, PT_BR_PATTERNS[pattern] || pattern, { locale: ptBR });
};

/**
 * Formats a Unix timestamp into a human-readable time format.
 * @param {number} time - Unix timestamp.
 * @param {string} [dateFormat='h:mm a'] - Desired format of the time.
 * @returns {string} Formatted time string.
 */
export const messageStamp = (time, dateFormat = 'h:mm a') => {
  const unixTime = fromUnixTime(time);
  return formatInLocale(unixTime, dateFormat);
};

/**
 * Provides a formatted timestamp, adjusting the format based on the current year.
 * @param {number} time - Unix timestamp.
 * @param {string} [dateFormat='MMM d, yyyy'] - Desired date format.
 * @returns {string} Formatted date string.
 */
export const messageTimestamp = (time, dateFormat = 'MMM d, yyyy') => {
  const messageTime = fromUnixTime(time);
  const now = new Date();
  const messageDate = formatInLocale(messageTime, dateFormat);
  if (!isSameYear(messageTime, now)) {
    return formatInLocale(messageTime, 'LLL d y, h:mm a');
  }
  return messageDate;
};

/**
 * Formats a Unix timestamp relative to today: the time for today, a caller-
 * supplied label for yesterday, and a date otherwise. The yesterday label is
 * passed in so the caller keeps ownership of translation.
 * @param {number} time - Unix timestamp.
 * @param {string} yesterdayLabel - Localized label shown for yesterday.
 * @returns {string} Formatted timestamp string.
 */
export const relativeDayTimestamp = (time, yesterdayLabel) => {
  const date = fromUnixTime(time);
  if (isToday(date)) return formatInLocale(date, 'h:mm a');
  if (isYesterday(date)) return yesterdayLabel;
  if (isThisYear(date)) return formatInLocale(date, 'MMM d');
  return formatInLocale(date, 'MMM d, yyyy');
};

/**
 * Converts a Unix timestamp to a relative time string in the active locale
 * (e.g., "3 hours ago", "há 3 horas").
 * @param {number} time - Unix timestamp.
 * @returns {string} Relative time string; empty string for missing input.
 */
export const dynamicTime = time => {
  const date = time ? fromUnixTime(Number(time)) : null;
  if (!date || Number.isNaN(date.getTime())) return '';

  const diffInSeconds = (date.getTime() - Date.now()) / 1000;
  const { unit, seconds } =
    RELATIVE_TIME_UNITS.find(
      relativeUnit => Math.abs(diffInSeconds) >= relativeUnit.seconds
    ) || RELATIVE_TIME_UNITS[RELATIVE_TIME_UNITS.length - 1];

  return relativeTimeFormatter(relativeTimeLocale.value).format(
    Math.round(diffInSeconds / seconds),
    unit
  );
};

/**
 * Formats a Unix timestamp into a specified date format.
 * @param {number} time - Unix timestamp.
 * @param {string} [dateFormat='MMM d, yyyy'] - Desired date format.
 * @returns {string} Formatted date string.
 */
export const dateFormat = (time, df = 'MMM d, yyyy') => {
  const unixTime = fromUnixTime(time);
  return formatInLocale(unixTime, df);
};

/**
 * Converts a Unix timestamp to a compact relative time string (e.g., "3d"),
 * optionally spelling out the relative sense ("3d ago", "há 3d").
 * @param {number} time - Unix timestamp.
 * @param {boolean} [withAgo=false] - Whether to spell out the relative sense.
 * @returns {string} Compact time string; empty string for missing input.
 */
export const shortTimeAgo = (time, withAgo = false) => {
  const date = time ? fromUnixTime(Number(time)) : null;
  if (!date || Number.isNaN(date.getTime())) return '';

  const elapsedSeconds = Math.abs((Date.now() - date.getTime()) / 1000);
  if (elapsedSeconds < 60) {
    return isPortuguese() ? 'agora' : 'now';
  }

  const { seconds, suffix } = COMPACT_TIME_UNITS.find(
    compactUnit => elapsedSeconds >= compactUnit.seconds
  );
  const compact = `${Math.floor(elapsedSeconds / seconds)}${suffix}`;

  if (!withAgo) return compact;

  return isPortuguese() ? `há ${compact}` : `${compact} ago`;
};

/**
 * Formats a duration in seconds into mm:ss or hh:mm:ss.
 * @param {number|string} durationInSeconds - Duration in seconds.
 * @returns {string} Formatted duration string. Empty string for invalid input.
 */
export const formatDuration = durationInSeconds => {
  if (durationInSeconds === null || durationInSeconds === undefined) return '';

  const totalSeconds = Number(durationInSeconds);
  if (Number.isNaN(totalSeconds) || totalSeconds < 0) return '';

  const hours = Math.floor(totalSeconds / 3600);
  const minutes = Math.floor((totalSeconds % 3600) / 60);
  const seconds = totalSeconds % 60;

  const mm = minutes.toString().padStart(2, '0');
  const ss = seconds.toString().padStart(2, '0');
  if (hours > 0) {
    return `${hours.toString().padStart(2, '0')}:${mm}:${ss}`;
  }
  return `${mm}:${ss}`;
};

/**
 * Calculates the difference in days between now and a given timestamp.
 * @param {Date} now - Current date/time.
 * @param {number} timestampInSeconds - Unix timestamp in seconds.
 * @returns {number} Number of days difference.
 */
export const getDayDifferenceFromNow = (now, timestampInSeconds) => {
  const date = new Date(timestampInSeconds * 1000);
  return differenceInDays(now, date);
};

/**
 * Checks if more than 24 hours have passed since a given timestamp.
 * Useful for determining if retry/refresh actions should be disabled.
 * @param {number} timestamp - Unix timestamp.
 * @returns {boolean} True if more than 24 hours have passed.
 */
export const hasOneDayPassed = timestamp => {
  if (!timestamp) return true; // Defensive check
  return getDayDifferenceFromNow(new Date(), timestamp) >= 1;
};
