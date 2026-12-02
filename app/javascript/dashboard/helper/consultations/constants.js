export const CONSULTATION_STATUS_OPTIONS = [
  { value: 'scheduled', labelKey: 'CONSULTATIONS.STATUSES.SCHEDULED' },
  { value: 'completed', labelKey: 'CONSULTATIONS.STATUSES.COMPLETED' },
  { value: 'canceled', labelKey: 'CONSULTATIONS.STATUSES.CANCELED' },
];

// Label (badge) only accepts these design-system colors.
export const CONSULTATION_STATUS_COLORS = {
  scheduled: 'blue',
  completed: 'teal',
  canceled: 'slate',
};

export const statusLabelKey = status => {
  const option = CONSULTATION_STATUS_OPTIONS.find(
    item => item.value === status
  );
  return option ? option.labelKey : CONSULTATION_STATUS_OPTIONS[0].labelKey;
};

export const statusColor = status =>
  CONSULTATION_STATUS_COLORS[status] || 'slate';

// The API returns `scheduled_at` as ISO 8601; JS renders it in local time.
export const formatConsultationDateTime = value => {
  if (!value) return '—';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '—';
  return date.toLocaleString('pt-BR', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
};

// `<input type="datetime-local">` expects `YYYY-MM-DDTHH:mm` in local time.
export const toDateTimeInput = value => {
  if (!value) return '';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '';
  const pad = number => String(number).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}T${pad(
    date.getHours()
  )}:${pad(date.getMinutes())}`;
};

export const fromDateTimeInput = value => {
  if (!value) return null;
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return null;
  return date.toISOString();
};
