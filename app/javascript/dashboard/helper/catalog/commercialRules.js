// What each kind of condition may depend on: the same list as CommercialRules::Kinds.
const COMMON = ['payment', 'city', 'period', 'weekday', 'delivery', 'question'];
export const CONDITIONS = {
  price: ['city', 'period', 'weekday', 'payment', 'question'],
  package: ['period', 'weekday', 'question'],
  discount: ['quantity', 'times', 'subtotal', ...COMMON],
  surcharge: ['quantity', 'times', ...COMMON],
  fee: ['quantity', 'times', 'subtotal', ...COMMON],
  freight: ['period', 'weekday', 'question'],
  minimum: ['city', 'period', 'weekday', 'delivery', 'question'],
  installments: [],
};

export const KINDS = Object.keys(CONDITIONS);
export const NUMERIC = ['quantity', 'times', 'subtotal'];
export const COMPARISONS = ['gt', 'gte', 'lt', 'lte', 'eq', 'between'];
export const PAYMENTS = ['pix', 'cash', 'debit', 'credit', 'boleto'];
export const CHARGED_PER = {
  discount: ['order', 'unit'],
  surcharge: ['order', 'unit', 'time', 'unit_time'],
  fee: ['order', 'unit', 'time', 'unit_time'],
};
export const NEEDS_SCOPE = ['price', 'package'];

export const emptyFreightRow = () => ({
  places: [],
  amount: '',
  free_from: '',
  free_op: '',
  minimum: '',
});

// Nothing that changes a price is chosen for the person: those start empty.
const BLANK = {
  price: () => ({ amount: '', tiers: [], tier_by: 'quantity' }),
  package: () => ({ size: '', by: 'quantity', amount: '', extra: '' }),
  discount: () => ({ percent: '', amount: '', per: '', combine: '' }),
  surcharge: () => ({ percent: '', amount: '', per: '' }),
  fee: () => ({ amount: '', per: '', required: '' }),
  freight: () => ({ rows: [emptyFreightRow()], others: { amount: '' } }),
  minimum: () => ({ measure: '', value: '', action: '' }),
  installments: () => ({
    max: '',
    min_installment: '',
    min_total: '',
    min_total_op: '',
  }),
};

const copy = value => JSON.parse(JSON.stringify(value ?? null));

export const formTerms = (kind, terms = {}) => {
  const given = copy(terms) || {};
  return {
    ...(BLANK[kind]?.() || {}),
    ...given,
    ...(kind === 'freight' && {
      rows: (given.rows?.length ? given.rows : [{}]).map(row => ({
        ...emptyFreightRow(),
        ...row,
      })),
      others: { amount: '', ...given.others },
    }),
    scope: { products: [], categories: [], except: [], ...given.scope },
    conditions: given.conditions || [],
    valid_from: given.valid_from || '',
    valid_until: given.valid_until || '',
  };
};

export const blankCondition = field => {
  if (NUMERIC.includes(field)) return { field, op: '', value: '' };
  if (field === 'period')
    return { field, op: 'in', periods: [{ from: '', to: '' }] };
  if (field === 'delivery') return { field, value: '' };
  if (field === 'question') return { field, label: '', expects: true };
  return { field, op: 'in', values: [] };
};

// "12-20" in the API, "20/12" on the screen.
export const dayFromApi = day => (day || '').split('-').reverse().join('/');
export const dayToApi = text => {
  const match = text.trim().match(/^(\d{1,2})\/(\d{1,2})$/);
  return match
    ? `${match[2].padStart(2, '0')}-${match[1].padStart(2, '0')}`
    : text.trim();
};

export const splitPlaces = text =>
  text
    .split(/[,;\n]/)
    .map(place => place.trim())
    .filter(Boolean);
