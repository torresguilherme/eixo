// The events a Salesbot flow can start on, in the order the trigger picker lists them.
// Mirrors AutomationFlow::FLOW_EVENTS on the backend; `i18nKey` is under
// CRM.AUTOMATIONS.EVENTS.
export const FLOW_EVENTS = [
  { value: 'deal_created', i18nKey: 'DEAL_CREATED' },
  { value: 'deal_stage_changed', i18nKey: 'DEAL_STAGE_CHANGED' },
  { value: 'deal_won', i18nKey: 'DEAL_WON' },
  { value: 'deal_lost', i18nKey: 'DEAL_LOST' },
  { value: 'proposal_unanswered', i18nKey: 'PROPOSAL_UNANSWERED' },
  { value: 'conversation_created', i18nKey: 'CONVERSATION_CREATED' },
  { value: 'message_created', i18nKey: 'MESSAGE_CREATED' },
  { value: 'first_message_of_day', i18nKey: 'FIRST_MESSAGE_OF_DAY' },
  { value: 'conversation_opened', i18nKey: 'CONVERSATION_OPENED' },
  { value: 'conversation_resolved', i18nKey: 'CONVERSATION_RESOLVED' },
];

export const flowEventOptions = t =>
  FLOW_EVENTS.map(({ value, i18nKey }) => ({
    value,
    label: t(`CRM.AUTOMATIONS.EVENTS.${i18nKey}`),
  }));

export const flowEventLabel = (t, eventName) =>
  flowEventOptions(t).find(option => option.value === eventName)?.label || '';
