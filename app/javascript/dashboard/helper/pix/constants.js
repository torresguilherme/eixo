export const DEFAULT_PIX_CURRENCY = 'BRL';

// The API returns the status as a snake_case string. Each status maps to a
// label key and a design-system badge color.
export const PIX_STATUS_OPTIONS = [
  { value: 'pending', labelKey: 'PIX.STATUSES.PENDING' },
  { value: 'paid', labelKey: 'PIX.STATUSES.PAID' },
  { value: 'expired', labelKey: 'PIX.STATUSES.EXPIRED' },
  { value: 'canceled', labelKey: 'PIX.STATUSES.CANCELED' },
];

// WBadge (Label) only accepts these design-system colors.
export const PIX_STATUS_COLORS = {
  pending: 'amber',
  paid: 'teal',
  expired: 'slate',
  canceled: 'ruby',
};

export const statusLabelKey = status => {
  const option = PIX_STATUS_OPTIONS.find(item => item.value === status);
  return option ? option.labelKey : PIX_STATUS_OPTIONS[0].labelKey;
};

export const statusColor = status => PIX_STATUS_COLORS[status] || 'slate';

export const formatPixCurrency = (value, currency = DEFAULT_PIX_CURRENCY) => {
  const amount = Number(value) || 0;

  try {
    return new Intl.NumberFormat('pt-BR', {
      style: 'currency',
      currency: currency || DEFAULT_PIX_CURRENCY,
      maximumFractionDigits: 2,
    }).format(amount);
  } catch {
    return amount.toFixed(2);
  }
};

// Pix timestamps (expires_at, paid_at, created_at...) are unix seconds.
export const formatPixDateTime = value => {
  if (!value) return '—';
  const parsed = new Date(Number(value) * 1000);
  if (Number.isNaN(parsed.getTime())) return '—';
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
