export const DEFAULT_FINANCE_CURRENCY = 'BRL';

export const FINANCE_TRANSACTION_KINDS = [
  { value: 'income', labelKey: 'FINANCE.KINDS.INCOME' },
  { value: 'expense', labelKey: 'FINANCE.KINDS.EXPENSE' },
];

export const FINANCE_STATUS_OPTIONS = [
  { value: 'planned', labelKey: 'FINANCE.STATUSES.PLANNED' },
  { value: 'paid', labelKey: 'FINANCE.STATUSES.PAID' },
  { value: 'canceled', labelKey: 'FINANCE.STATUSES.CANCELED' },
];

// The ways an owner looks at the entries, and the list filters behind each one.
export const FINANCE_VIEWS = [
  { value: 'all', filters: {} },
  { value: 'receivable', filters: { kind: 'income', status: 'planned' } },
  { value: 'payable', filters: { kind: 'expense', status: 'planned' } },
  { value: 'overdue', filters: { due: 'overdue' } },
  { value: 'received', filters: { kind: 'income', status: 'paid' } },
  { value: 'paid', filters: { kind: 'expense', status: 'paid' } },
  { value: 'canceled', filters: { status: 'canceled' } },
];

export const FINANCE_ACCOUNT_KINDS = [
  { value: 'bank', labelKey: 'FINANCE.ACCOUNT_KINDS.BANK' },
  { value: 'cash', labelKey: 'FINANCE.ACCOUNT_KINDS.CASH' },
  { value: 'other', labelKey: 'FINANCE.ACCOUNT_KINDS.OTHER' },
];

// Categories flagged "both" apply to income and expense entries alike.
export const FINANCE_CATEGORY_KIND_BOTH = 'both';

export const FINANCE_CATEGORY_KINDS = [
  { value: 'income', labelKey: 'FINANCE.KINDS.INCOME' },
  { value: 'expense', labelKey: 'FINANCE.KINDS.EXPENSE' },
  { value: FINANCE_CATEGORY_KIND_BOTH, labelKey: 'FINANCE.KINDS.BOTH' },
];

// The amount already carries green/red: the kind badge stays neutral so it
// does not compete with the status badge next to it.
export const FINANCE_KIND_COLORS = {
  income: 'slate',
  expense: 'slate',
  both: 'slate',
};

export const FINANCE_ACCOUNT_KIND_COLORS = {
  bank: 'blue',
  cash: 'teal',
  other: 'slate',
};

const ALL_KIND_OPTIONS = [
  ...FINANCE_TRANSACTION_KINDS,
  ...FINANCE_CATEGORY_KINDS,
];

const findLabelKey = (options, value, fallback) => {
  const option = options.find(item => item.value === value);
  return option ? option.labelKey : fallback;
};

export const statusLabelKey = status =>
  findLabelKey(FINANCE_STATUS_OPTIONS, status, 'FINANCE.STATUSES.PLANNED');

// Label (badge) only accepts these design-system colors.
export const situationColor = ({ status, overdue }) => {
  if (overdue) return 'ruby';
  return { planned: 'amber', paid: 'teal' }[status] || 'slate';
};

export const situationLabelKey = ({ kind, status, overdue }) => {
  if (overdue) return 'FINANCE.SITUATIONS.OVERDUE';
  if (status === 'canceled') return 'FINANCE.STATUSES.CANCELED';
  const side = kind === 'expense' ? 'EXPENSE' : 'INCOME';
  return `FINANCE.SITUATIONS.${status === 'paid' ? 'PAID' : 'PLANNED'}_${side}`;
};

export const kindLabelKey = kind =>
  findLabelKey(ALL_KIND_OPTIONS, kind, 'FINANCE.KINDS.INCOME');

export const kindColor = kind => FINANCE_KIND_COLORS[kind] || 'slate';

export const accountKindLabelKey = kind =>
  findLabelKey(FINANCE_ACCOUNT_KINDS, kind, 'FINANCE.ACCOUNT_KINDS.BANK');

export const accountKindColor = kind =>
  FINANCE_ACCOUNT_KIND_COLORS[kind] || 'slate';

export const formatFinanceCurrency = (
  value,
  currency = DEFAULT_FINANCE_CURRENCY
) => {
  const amount = Number(value) || 0;

  try {
    return new Intl.NumberFormat('pt-BR', {
      style: 'currency',
      currency: currency || DEFAULT_FINANCE_CURRENCY,
      maximumFractionDigits: 2,
    }).format(amount);
  } catch {
    return amount.toFixed(2);
  }
};

// The API returns `due_date` as an ISO date (yyyy-mm-dd). Parsing it as a Date
// would shift the day in negative timezones, so the parts are read directly.
export const formatFinanceDate = value => {
  if (!value) return '—';
  const [year, month, day] = String(value).split('-');
  if (!year || !month || !day) return '—';
  return `${day}/${month}/${year}`;
};

// `paid_at` and other timestamps are unix seconds.
export const formatFinanceDateTime = value => {
  if (!value) return '—';
  const parsed = new Date(Number(value) * 1000);
  if (Number.isNaN(parsed.getTime())) return '—';
  const date = parsed.toLocaleDateString('pt-BR');
  const time = parsed.toLocaleTimeString('pt-BR', {
    hour: '2-digit',
    minute: '2-digit',
  });
  return `${date} ${time}`;
};

const isoDate = date => {
  const pad = number => String(number).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
};

export const todayIsoDate = () => isoDate(new Date());

export const FINANCE_PERIODS = [
  'all',
  'this_month',
  'last_month',
  'next_30_days',
  'this_year',
  'custom',
];

// First and last day of a named period, both included.
export const periodRange = (period, now = new Date()) => {
  const day = (year, month, date) => isoDate(new Date(year, month, date));
  const [year, month, date] = [
    now.getFullYear(),
    now.getMonth(),
    now.getDate(),
  ];
  const ranges = {
    this_month: [day(year, month, 1), day(year, month + 1, 0)],
    last_month: [day(year, month - 1, 1), day(year, month, 0)],
    next_30_days: [day(year, month, date), day(year, month, date + 30)],
    this_year: [day(year, 0, 1), day(year, 11, 31)],
  };
  const [startDate, endDate] = ranges[period] || ['', ''];
  return { startDate, endDate };
};

// Sent when an entry is created: a retry with the same key never saves it twice.
// `randomUUID` does not exist on plain HTTP.
export const newIdempotencyKey = () =>
  globalThis.crypto?.randomUUID?.() ||
  `finance-${Date.now()}-${Math.random().toString(36).slice(2)}`;

// A cancelled entry is frozen and a refund is only cancelled.
export const isEditable = ({ status, reversalOfId }) =>
  status !== 'canceled' && !reversalOfId;
