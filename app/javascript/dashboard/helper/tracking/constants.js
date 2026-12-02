export const DEFAULT_TRACKING_CURRENCY = 'BRL';

// The API returns channels as snake_case strings. Each channel maps to a label
// key and a design-system badge color.
export const CHANNEL_KEYS = {
  google_ads: 'TRACKING.CHANNELS.GOOGLE_ADS',
  google_organic: 'TRACKING.CHANNELS.GOOGLE_ORGANIC',
  meta_ads: 'TRACKING.CHANNELS.META_ADS',
  instagram: 'TRACKING.CHANNELS.INSTAGRAM',
  facebook: 'TRACKING.CHANNELS.FACEBOOK',
  tiktok: 'TRACKING.CHANNELS.TIKTOK',
  youtube: 'TRACKING.CHANNELS.YOUTUBE',
  referral: 'TRACKING.CHANNELS.REFERRAL',
  email: 'TRACKING.CHANNELS.EMAIL',
  site: 'TRACKING.CHANNELS.SITE',
  other: 'TRACKING.CHANNELS.OTHER',
  direct: 'TRACKING.CHANNELS.DIRECT',
};

export const channelLabelKey = channel =>
  CHANNEL_KEYS[channel] || CHANNEL_KEYS.other;

// WBadge only accepts these design-system colors.
export const CHANNEL_COLORS = {
  google_ads: 'amber',
  google_organic: 'blue',
  meta_ads: 'blue',
  instagram: 'ruby',
  facebook: 'iris',
  tiktok: 'slate',
  youtube: 'ruby',
  referral: 'teal',
  email: 'amber',
  site: 'iris',
  other: 'slate',
  direct: 'slate',
};

export const channelColor = channel => CHANNEL_COLORS[channel] || 'slate';

export const PROVIDER_OPTIONS = [
  { value: 'google_ads', labelKey: 'TRACKING.PROVIDERS.GOOGLE_ADS' },
  { value: 'meta_ads', labelKey: 'TRACKING.PROVIDERS.META_ADS' },
  { value: 'tiktok_ads', labelKey: 'TRACKING.PROVIDERS.TIKTOK_ADS' },
  { value: 'microsoft_ads', labelKey: 'TRACKING.PROVIDERS.MICROSOFT_ADS' },
  { value: 'ga4', labelKey: 'TRACKING.PROVIDERS.GA4' },
  { value: 'other_paid', labelKey: 'TRACKING.PROVIDERS.OTHER_PAID' },
  { value: 'manual', labelKey: 'TRACKING.PROVIDERS.MANUAL' },
  { value: 'organic', labelKey: 'TRACKING.PROVIDERS.ORGANIC' },
];

export const STATUS_OPTIONS = [
  { value: 'active', labelKey: 'TRACKING.STATUSES.ACTIVE' },
  { value: 'paused', labelKey: 'TRACKING.STATUSES.PAUSED' },
  { value: 'ended', labelKey: 'TRACKING.STATUSES.ENDED' },
];

export const OBJECTIVE_OPTIONS = [
  { value: 'leads', labelKey: 'TRACKING.OBJECTIVES.LEADS' },
  { value: 'sales', labelKey: 'TRACKING.OBJECTIVES.SALES' },
  { value: 'whatsapp', labelKey: 'TRACKING.OBJECTIVES.WHATSAPP' },
  { value: 'branding', labelKey: 'TRACKING.OBJECTIVES.BRANDING' },
];

export const WINDOW_OPTIONS = [
  { value: 7, labelKey: 'TRACKING.OVERVIEW.WINDOW_7' },
  { value: 30, labelKey: 'TRACKING.OVERVIEW.WINDOW_30' },
  { value: 90, labelKey: 'TRACKING.OVERVIEW.WINDOW_90' },
];

export const activeLabelKey = active =>
  active ? 'TRACKING.COMMON.ACTIVE' : 'TRACKING.COMMON.INACTIVE';

export const formatTrackingCurrency = (
  value,
  currency = DEFAULT_TRACKING_CURRENCY
) => {
  const amount = Number(value) || 0;

  try {
    return new Intl.NumberFormat('pt-BR', {
      style: 'currency',
      currency: currency || DEFAULT_TRACKING_CURRENCY,
      maximumFractionDigits: 2,
    }).format(amount);
  } catch {
    return amount.toFixed(2);
  }
};

const normalizeTrackingDate = value => {
  if (!value) return null;
  const parsed = new Date(value);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
};

export const formatTrackingDate = value => {
  if (!value) return '—';
  // Date-only values are parsed as UTC and can shift a day in western timezones.
  const dateOnly = /^(\d{4})-(\d{2})-(\d{2})/.exec(value);
  if (dateOnly) return `${dateOnly[3]}/${dateOnly[2]}/${dateOnly[1]}`;

  const parsed = normalizeTrackingDate(value);
  if (!parsed) return '—';
  return parsed.toLocaleDateString('pt-BR', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
  });
};

export const formatTrackingDateTime = value => {
  const parsed = normalizeTrackingDate(value);
  if (!parsed) return '—';
  const date = parsed.toLocaleDateString('pt-BR', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
  });
  const time = parsed.toLocaleTimeString('pt-BR', {
    hour: '2-digit',
    minute: '2-digit',
  });
  return `${date} ${time}`;
};
