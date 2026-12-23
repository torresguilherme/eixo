export const CALENDAR_EVENT_KINDS = [
  { value: 'meeting', labelKey: 'CALENDAR.KINDS.MEETING' },
  { value: 'task', labelKey: 'CALENDAR.KINDS.TASK' },
  { value: 'reminder', labelKey: 'CALENDAR.KINDS.REMINDER' },
];

export const CALENDAR_EVENT_STATUSES = [
  { value: 'scheduled', labelKey: 'CALENDAR.STATUSES.SCHEDULED' },
  { value: 'done', labelKey: 'CALENDAR.STATUSES.DONE' },
  { value: 'canceled', labelKey: 'CALENDAR.STATUSES.CANCELED' },
];

// Lead times offered for the email reminder, in minutes ('' disables it).
export const CALENDAR_REMINDER_OPTIONS = [
  { value: '', labelKey: 'CALENDAR.REMINDERS.NONE' },
  { value: '15', labelKey: 'CALENDAR.REMINDERS.MINUTES_15' },
  { value: '30', labelKey: 'CALENDAR.REMINDERS.MINUTES_30' },
  { value: '60', labelKey: 'CALENDAR.REMINDERS.HOUR_1' },
  { value: '120', labelKey: 'CALENDAR.REMINDERS.HOURS_2' },
  { value: '1440', labelKey: 'CALENDAR.REMINDERS.DAY_1' },
];

// Label (badge) only accepts these design-system colors.
export const CALENDAR_KIND_COLORS = {
  meeting: 'blue',
  task: 'iris',
  reminder: 'amber',
};

export const CALENDAR_STATUS_COLORS = {
  scheduled: 'amber',
  done: 'teal',
  canceled: 'slate',
};

const findLabelKey = (options, value, fallback) => {
  const option = options.find(item => item.value === value);
  return option ? option.labelKey : fallback;
};

export const kindLabelKey = kind =>
  findLabelKey(CALENDAR_EVENT_KINDS, kind, 'CALENDAR.KINDS.MEETING');

export const kindColor = kind => CALENDAR_KIND_COLORS[kind] || 'slate';

export const statusLabelKey = status =>
  findLabelKey(CALENDAR_EVENT_STATUSES, status, 'CALENDAR.STATUSES.SCHEDULED');

export const statusColor = status => CALENDAR_STATUS_COLORS[status] || 'slate';

// The API returns datetimes as ISO 8601 with a timezone offset; JS renders them
// in the viewer's local time.
export const formatCalendarDateTime = value => {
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

// Converts a `datetime-local` value back to an ISO string the API understands.
export const fromDateTimeInput = value => {
  if (!value) return null;
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return null;
  return date.toISOString();
};

export const formatCalendarDuration = minutes => {
  const total = Number(minutes);
  if (!total || total <= 0) return '—';
  const hours = Math.floor(total / 60);
  const remaining = total % 60;
  if (!hours) return `${remaining}min`;
  if (!remaining) return `${hours}h`;
  return `${hours}h ${remaining}min`;
};

const SYNC_ERRORS = ['reauthorize', 'unavailable', 'rejected'];

// Failures are stored as codes; older rows hold the raw message from Google.
export const syncErrorKey = code =>
  `CALENDAR.SYNC_ERRORS.${(SYNC_ERRORS.includes(code) ? code : 'unknown').toUpperCase()}`;
