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

// The backend has no metrics endpoint, so dashboards aggregate the paginated
// list client side. This caps how many pages we walk.
export const CRM_METRICS_MAX_PAGES = 20;

export const DEFAULT_DEAL_CURRENCY = 'USD';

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
