export const CRM_DEAL_STATUSES = {
  OPEN: 'open',
  WON: 'won',
  LOST: 'lost',
};

export const CRM_TASK_STATUSES = {
  OPEN: 'open',
  DONE: 'done',
  CANCELLED: 'cancelled',
};

export const CRM_STAGE_TYPES = {
  OPEN: 'open',
  WON: 'won',
  LOST: 'lost',
};

// Matches RESULTS_PER_PAGE in the deals controller.
export const CRM_DEALS_PER_PAGE = 25;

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

// AI lead-score bands written by the backend (see LeadScoring::SignalsService).
export const CRM_AI_SCORE_BANDS = {
  COLD: 'cold',
  WARM: 'warm',
  HOT: 'hot',
};

export const AI_SCORE_BAND_I18N_KEYS = {
  [CRM_AI_SCORE_BANDS.COLD]: 'CRM.DEALS.AI_SCORE.BANDS.COLD',
  [CRM_AI_SCORE_BANDS.WARM]: 'CRM.DEALS.AI_SCORE.BANDS.WARM',
  [CRM_AI_SCORE_BANDS.HOT]: 'CRM.DEALS.AI_SCORE.BANDS.HOT',
};

export const AI_SCORE_BAND_COLORS = {
  [CRM_AI_SCORE_BANDS.COLD]: 'blue',
  [CRM_AI_SCORE_BANDS.WARM]: 'amber',
  [CRM_AI_SCORE_BANDS.HOT]: 'teal',
};
