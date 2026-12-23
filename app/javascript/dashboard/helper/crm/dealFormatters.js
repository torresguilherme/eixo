import { interfaceLocale } from 'dashboard/helper/interfaceLocale';
import {
  DEFAULT_DEAL_CURRENCY,
  STAGE_COLOR_FALLBACK,
} from 'dashboard/helper/crm/constants';

export const formatDealValue = (
  value,
  currency,
  locale = interfaceLocale()
) => {
  const amount = Number(value) || 0;

  try {
    return new Intl.NumberFormat(locale, {
      style: 'currency',
      currency: currency || DEFAULT_DEAL_CURRENCY,
      maximumFractionDigits: 2,
    }).format(amount);
  } catch {
    return amount.toFixed(2);
  }
};

// A business date without a time ("2026-12-15", like the expected close
// date) is a calendar day, not an instant: `new Date('2026-12-15')` would be
// UTC midnight and show the day before in Brazil, so read it as that local day.
const DATE_ONLY = /^(\d{4})-(\d{2})-(\d{2})$/;

const localDay = (year, month, day) => {
  const date = new Date(year, month - 1, day);
  const sameDay =
    date.getFullYear() === year &&
    date.getMonth() === month - 1 &&
    date.getDate() === day;
  return sameDay ? date : null;
};

// The API serializes datetimes (instants) as epoch seconds; accept seconds,
// ISO timestamps and date-only business dates.
export const normalizeDealDate = date => {
  if (!date) return null;
  if (typeof date === 'number') return new Date(date * 1000);
  const dateOnly = DATE_ONLY.exec(String(date));
  if (dateOnly) return localDay(...dateOnly.slice(1).map(Number));
  const parsed = new Date(date);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
};

export const formatDealDate = date => {
  const parsed = normalizeDealDate(date);
  if (!parsed) return '—';
  return parsed.toLocaleDateString(interfaceLocale(), {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
  });
};

export const formatDealDateTime = date => {
  const parsed = normalizeDealDate(date);
  if (!parsed) return '—';
  return parsed.toLocaleString(interfaceLocale(), {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
};

export const dealStageColor = stage => stage?.color || STAGE_COLOR_FALLBACK;

export const humanizeDealAttribute = value => {
  if (!value) return '—';
  return String(value)
    .replace(/_/g, ' ')
    .replace(/\b\w/g, char => char.toUpperCase());
};
