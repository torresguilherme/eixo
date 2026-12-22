export const CRM_DEAL_STATUSES = {
  OPEN: 'open',
  WON: 'won',
  LOST: 'lost',
};

export const CRM_STAGE_TYPES = {
  OPEN: 'open',
  WON: 'won',
  LOST: 'lost',
};

// Matches RESULTS_PER_PAGE in the deals controller.
export const CRM_DEALS_PER_PAGE = 25;
export const CRM_UNASSIGNED = 'unassigned';
export const CRM_DEAL_LIST_ORDERS = {
  NEWEST: 'newest',
  OLDEST: 'oldest',
};

// The pipeline board loads every deal of the selected pipeline. This caps how
// many pages we walk so an oversized pipeline cannot hang the board.
export const CRM_DEALS_MAX_PAGES = 20;

export const DEFAULT_DEAL_CURRENCY = 'BRL';

// ISO 4217 codes offered when editing a deal. Values feed Intl.NumberFormat, so
// they must be real codes; the backend rejects anything that is not three
// uppercase letters.
export const DEAL_CURRENCIES = [
  'BRL',
  'USD',
  'EUR',
  'GBP',
  'ARS',
  'BOB',
  'CLP',
  'COP',
  'MXN',
  'PEN',
  'PYG',
  'UYU',
  'CAD',
  'AUD',
  'NZD',
  'CHF',
  'JPY',
  'CNY',
  'INR',
  'SGD',
  'HKD',
  'SEK',
  'NOK',
  'DKK',
  'PLN',
  'ZAR',
  'AED',
  'ILS',
];

export const STAGE_COLOR_FALLBACK = '#1f93ff';

export const STAGE_TYPE_I18N_KEYS = {
  [CRM_STAGE_TYPES.OPEN]: 'CRM.STAGE_TYPES.OPEN',
  [CRM_STAGE_TYPES.WON]: 'CRM.STAGE_TYPES.WON',
  [CRM_STAGE_TYPES.LOST]: 'CRM.STAGE_TYPES.LOST',
};

export const DEAL_STATUS_I18N_KEYS = {
  [CRM_DEAL_STATUSES.OPEN]: 'CRM.DEAL_STATUS.OPEN',
  [CRM_DEAL_STATUSES.WON]: 'CRM.DEAL_STATUS.WON',
  [CRM_DEAL_STATUSES.LOST]: 'CRM.DEAL_STATUS.LOST',
};
