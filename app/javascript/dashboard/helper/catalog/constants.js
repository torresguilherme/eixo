export const PRODUCT_TYPES = {
  PRODUCT: 'product',
  SERVICE: 'service',
  DIGITAL: 'digital',
  INPUT: 'input',
  KIT: 'kit',
};

export const MOVEMENT_TYPES = {
  ENTRY: 'entry',
  EXIT: 'exit',
  ADJUSTMENT: 'adjustment',
};

export const DEFAULT_CATALOG_CURRENCY = 'BRL';

// Products carry no currency column, so inventory money is always formatted in
// the account's default currency.
export const PRODUCT_TYPE_I18N_KEYS = {
  [PRODUCT_TYPES.PRODUCT]: 'CATALOG.PRODUCT_TYPES.PRODUCT',
  [PRODUCT_TYPES.SERVICE]: 'CATALOG.PRODUCT_TYPES.SERVICE',
  [PRODUCT_TYPES.DIGITAL]: 'CATALOG.PRODUCT_TYPES.DIGITAL',
  [PRODUCT_TYPES.INPUT]: 'CATALOG.PRODUCT_TYPES.INPUT',
  [PRODUCT_TYPES.KIT]: 'CATALOG.PRODUCT_TYPES.KIT',
};

export const MOVEMENT_TYPE_I18N_KEYS = {
  [MOVEMENT_TYPES.ENTRY]: 'CATALOG.MOVEMENT_TYPES.ENTRY',
  [MOVEMENT_TYPES.EXIT]: 'CATALOG.MOVEMENT_TYPES.EXIT',
  [MOVEMENT_TYPES.ADJUSTMENT]: 'CATALOG.MOVEMENT_TYPES.ADJUSTMENT',
};

// Options are consumed by Select after callers translate `labelKey`.
export const PRODUCT_TYPE_OPTIONS = Object.values(PRODUCT_TYPES).map(value => ({
  value,
  labelKey: PRODUCT_TYPE_I18N_KEYS[value],
}));

export const MOVEMENT_TYPE_OPTIONS = Object.values(MOVEMENT_TYPES).map(
  value => ({
    value,
    labelKey: MOVEMENT_TYPE_I18N_KEYS[value],
  })
);

export const PRODUCT_TYPE_COLORS = {
  [PRODUCT_TYPES.PRODUCT]: 'slate',
  [PRODUCT_TYPES.SERVICE]: 'blue',
  [PRODUCT_TYPES.DIGITAL]: 'iris',
  [PRODUCT_TYPES.INPUT]: 'amber',
  [PRODUCT_TYPES.KIT]: 'teal',
};

export const MOVEMENT_TYPE_COLORS = {
  [MOVEMENT_TYPES.ENTRY]: 'teal',
  [MOVEMENT_TYPES.EXIT]: 'ruby',
  [MOVEMENT_TYPES.ADJUSTMENT]: 'amber',
};

export const activeLabelKey = active =>
  active ? 'CATALOG.COMMON.ACTIVE' : 'CATALOG.COMMON.INACTIVE';

export const formatCatalogCurrency = (
  value,
  currency = DEFAULT_CATALOG_CURRENCY
) => {
  const amount = Number(value) || 0;

  try {
    return new Intl.NumberFormat(undefined, {
      style: 'currency',
      currency: currency || DEFAULT_CATALOG_CURRENCY,
      maximumFractionDigits: 2,
    }).format(amount);
  } catch {
    return amount.toFixed(2);
  }
};

// The API serializes `occurred_at` as epoch seconds and `created_at` as ISO.
export const normalizeCatalogDate = date => {
  if (!date) return null;
  if (typeof date === 'number') return new Date(date * 1000);
  const parsed = new Date(date);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
};

export const formatCatalogDateTime = date => {
  const parsed = normalizeCatalogDate(date);
  if (!parsed) return '—';
  return parsed.toLocaleString(undefined, {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
};
