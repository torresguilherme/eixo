import {
  DEFAULT_DEAL_CURRENCY,
  STAGE_COLOR_FALLBACK,
} from 'dashboard/helper/crm/constants';

export const formatDealValue = (value, currency = DEFAULT_DEAL_CURRENCY) => {
  const amount = Number(value) || 0;

  try {
    return new Intl.NumberFormat(undefined, {
      style: 'currency',
      currency: currency || DEFAULT_DEAL_CURRENCY,
      maximumFractionDigits: 2,
    }).format(amount);
  } catch {
    return amount.toFixed(2);
  }
};

// The API serializes datetimes as epoch seconds; accept both seconds and ISO.
export const normalizeDealDate = date => {
  if (!date) return null;
  if (typeof date === 'number') return new Date(date * 1000);
  const parsed = new Date(date);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
};

// `locale` is the resolved application locale; when omitted the runtime default
// is used so the helpers stay usable outside a Vue/i18n context.
export const formatDealDate = (date, locale) => {
  const parsed = normalizeDealDate(date);
  if (!parsed) return '—';
  return parsed.toLocaleDateString(locale, {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
  });
};

export const formatDealDateTime = (date, locale) => {
  const parsed = normalizeDealDate(date);
  if (!parsed) return '—';
  return parsed.toLocaleString(locale, {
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
