export const DEFAULT_PROPOSAL_CURRENCY = 'BRL';

// The API returns the status as a snake_case string. Each status maps to a
// label key and a design-system badge color.
export const PROPOSAL_STATUS_OPTIONS = [
  { value: 'draft', labelKey: 'PROPOSALS.STATUSES.DRAFT' },
  { value: 'sent', labelKey: 'PROPOSALS.STATUSES.SENT' },
  { value: 'accepted', labelKey: 'PROPOSALS.STATUSES.ACCEPTED' },
  { value: 'rejected', labelKey: 'PROPOSALS.STATUSES.REJECTED' },
  { value: 'expired', labelKey: 'PROPOSALS.STATUSES.EXPIRED' },
  { value: 'canceled', labelKey: 'PROPOSALS.STATUSES.CANCELED' },
];

// WBadge (Label) only accepts these design-system colors.
export const PROPOSAL_STATUS_COLORS = {
  draft: 'slate',
  sent: 'blue',
  accepted: 'teal',
  rejected: 'ruby',
  expired: 'amber',
  canceled: 'slate',
};

export const statusLabelKey = status => {
  const option = PROPOSAL_STATUS_OPTIONS.find(item => item.value === status);
  return option ? option.labelKey : PROPOSAL_STATUS_OPTIONS[0].labelKey;
};

export const statusColor = status => PROPOSAL_STATUS_COLORS[status] || 'slate';

export const DISCOUNT_TYPE_OPTIONS = [
  { value: 'percentage', labelKey: 'PROPOSALS.DISCOUNT_TYPES.PERCENTAGE' },
  { value: 'fixed', labelKey: 'PROPOSALS.DISCOUNT_TYPES.FIXED' },
];

export const DOCUMENT_KIND_OPTIONS = [
  { value: 'generated', labelKey: 'PROPOSALS.DOCUMENT_KINDS.GENERATED' },
  { value: 'contract', labelKey: 'PROPOSALS.DOCUMENT_KINDS.CONTRACT' },
  { value: 'receipt', labelKey: 'PROPOSALS.DOCUMENT_KINDS.RECEIPT' },
  { value: 'other', labelKey: 'PROPOSALS.DOCUMENT_KINDS.OTHER' },
];

export const TEMPLATE_KIND_OPTIONS = [
  { value: 'proposal', labelKey: 'PROPOSALS.TEMPLATE_KINDS.PROPOSAL' },
  { value: 'document', labelKey: 'PROPOSALS.TEMPLATE_KINDS.DOCUMENT' },
];

export const formatProposalCurrency = (
  value,
  currency = DEFAULT_PROPOSAL_CURRENCY
) => {
  const amount = Number(value) || 0;

  try {
    return new Intl.NumberFormat('pt-BR', {
      style: 'currency',
      currency: currency || DEFAULT_PROPOSAL_CURRENCY,
      maximumFractionDigits: 2,
    }).format(amount);
  } catch {
    return amount.toFixed(2);
  }
};

const normalizeProposalDate = value => {
  if (!value) return null;
  const parsed = new Date(value);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
};

export const formatProposalDate = value => {
  if (!value) return '—';
  // Date-only values are parsed as UTC and can shift a day in western timezones.
  const dateOnly = /^(\d{4})-(\d{2})-(\d{2})/.exec(value);
  if (dateOnly) return `${dateOnly[3]}/${dateOnly[2]}/${dateOnly[1]}`;

  const parsed = normalizeProposalDate(value);
  if (!parsed) return '—';
  return parsed.toLocaleDateString('pt-BR', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
  });
};

// Proposal timestamps (sent_at, accepted_at, created_at...) are unix seconds.
export const formatProposalDateTime = value => {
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

export const itemLineTotal = item => {
  const quantity = Number(item?.quantity) || 0;
  const unitPrice = Number(item?.unitPrice) || 0;
  const discount = Number(item?.discount) || 0;
  return Math.max(quantity * unitPrice - discount, 0);
};
