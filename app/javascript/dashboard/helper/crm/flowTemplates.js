// Ready-made Salesbot flows an author can start from, so a new flow does not begin on a
// blank canvas. Each template is a plain `{ key, titleKey, subtitleKey, eventName, build }`
// where `build(t)` returns the step list the builder edits: `t` is the dialog's translate
// function, so the message bodies and task titles localize like the rest of the builder.
import {
  buildActionStep,
  buildAskStep,
  buildEndStep,
  buildIfStep,
  buildMessageStep,
  buildWaitStep,
} from './automationFlowPayload';

// A message step whose content is an i18n key resolved through `t`.
const messageFrom = (t, contentKey) => {
  const step = buildMessageStep();
  step.payload = { ...step.payload, content: t(contentKey) };
  return step;
};

// An ask step that captures the answer into `name`, prompted by an i18n key.
const askFor = (t, contentKey, name) => {
  const step = buildAskStep();
  step.payload = {
    ...step.payload,
    content: t(contentKey),
    target: { scope: 'variable', key: '', name },
  };
  return step;
};

// An action step such as labelling or creating a task, with translated params.
const actionFor = (actionName, params = []) => {
  const step = buildActionStep();
  step.payload = { action_name: actionName, action_params: params };
  return step;
};

// An if step branching on the deal value, with the two branches it chooses between.
const ifOver = (value, thenSteps, elseSteps) => {
  const step = buildIfStep();
  step.payload = {
    ...step.payload,
    conditions: [
      {
        attribute_key: 'deal_value',
        filter_operator: 'is_greater_than',
        values: String(value),
        query_operator: 'and',
      },
    ],
    then: thenSteps,
    else: elseSteps,
  };
  return step;
};

// The templates offered on flow creation. Labels live under `CRM.AUTOMATIONS.TEMPLATES`, so a
// template localizes exactly like the rest of the builder.
export const flowTemplates = [
  {
    key: 'welcome',
    icon: 'i-lucide-hand-heart',
    titleKey: 'CRM.AUTOMATIONS.TEMPLATES.WELCOME.TITLE',
    subtitleKey: 'CRM.AUTOMATIONS.TEMPLATES.WELCOME.SUBTITLE',
    nameKey: 'CRM.AUTOMATIONS.TEMPLATES.WELCOME.NAME',
    eventName: 'conversation_created',
    build: t => [
      messageFrom(t, 'CRM.AUTOMATIONS.TEMPLATES.WELCOME.GREETING'),
      askFor(t, 'CRM.AUTOMATIONS.TEMPLATES.WELCOME.ASK', 'nome'),
      buildEndStep(),
    ],
  },
  {
    key: 'proposal_followup',
    icon: 'i-lucide-clock-alert',
    titleKey: 'CRM.AUTOMATIONS.TEMPLATES.PROPOSAL.TITLE',
    subtitleKey: 'CRM.AUTOMATIONS.TEMPLATES.PROPOSAL.SUBTITLE',
    nameKey: 'CRM.AUTOMATIONS.TEMPLATES.PROPOSAL.NAME',
    eventName: 'deal_stage_changed',
    build: t => [
      buildWaitStep(1440),
      messageFrom(t, 'CRM.AUTOMATIONS.TEMPLATES.PROPOSAL.MESSAGE'),
      actionFor('create_task', [t('CRM.AUTOMATIONS.TEMPLATES.PROPOSAL.TASK')]),
      buildEndStep(),
    ],
  },
  {
    key: 'quick_qualify',
    icon: 'i-lucide-filter',
    titleKey: 'CRM.AUTOMATIONS.TEMPLATES.QUALIFY.TITLE',
    subtitleKey: 'CRM.AUTOMATIONS.TEMPLATES.QUALIFY.SUBTITLE',
    nameKey: 'CRM.AUTOMATIONS.TEMPLATES.QUALIFY.NAME',
    eventName: 'conversation_created',
    build: t => [
      askFor(t, 'CRM.AUTOMATIONS.TEMPLATES.QUALIFY.ASK', 'orcamento'),
      messageFrom(t, 'CRM.AUTOMATIONS.TEMPLATES.QUALIFY.FOLLOWUP'),
      ifOver(
        5000,
        [actionFor('add_label', ['hot'])],
        [actionFor('add_label', ['nurture'])]
      ),
      buildEndStep(),
    ],
  },
];
