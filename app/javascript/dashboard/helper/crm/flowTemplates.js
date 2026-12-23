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
  buildSurveyStep,
  buildWaitStep,
} from './automationFlowPayload';

// A message step whose content is an i18n key resolved through `t`. `params` fills the
// translation's placeholders; a Liquid token such as {{contact.first_name}} goes in this
// way, since vue-i18n reads braces in the text itself as its own placeholders.
const messageFrom = (t, contentKey, params = {}) => {
  const step = buildMessageStep();
  step.payload = { ...step.payload, content: t(contentKey, params) };
  return step;
};

const CONTACT_FIRST_NAME = { name: '{{contact.first_name}}' };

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

const segmentTaskTemplate = ({
  key,
  icon,
  segments,
  eventName,
  translation,
}) => {
  const prefix = `CRM.AUTOMATIONS.TEMPLATES.${translation}`;
  return {
    key,
    icon,
    segments,
    eventName,
    titleKey: `${prefix}.TITLE`,
    subtitleKey: `${prefix}.SUBTITLE`,
    nameKey: `${prefix}.NAME`,
    build: t => [
      actionFor('create_task', [t(`${prefix}.TASK`)]),
      buildEndStep(),
    ],
  };
};

// An ask step answered with buttons: each option stores its `value` into `name`, so a
// later if step can branch on the choice (as a Kommo bot does with its buttons).
const askWithButtons = (t, contentKey, name, options) => {
  const step = askFor(t, contentKey, name);
  step.payload = {
    ...step.payload,
    content_type: 'input_select',
    items: options.map(({ titleKey, value }) => ({
      title: t(titleKey),
      value,
      uri: '',
    })),
  };
  return step;
};

// An if step branching on an answer captured earlier in the run.
const ifAnswer = (name, value, thenSteps, elseSteps) => {
  const step = buildIfStep();
  step.payload = {
    ...step.payload,
    condition_source: 'variable',
    conditions: [
      {
        attribute_key: name,
        filter_operator: 'equal_to',
        values: value,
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
  segmentTaskTemplate({
    key: 'clinic_schedule',
    icon: 'i-lucide-calendar-check',
    segments: ['clinic'],
    eventName: 'conversation_created',
    translation: 'CLINIC_SCHEDULE',
  }),
  segmentTaskTemplate({
    key: 'retail_order',
    icon: 'i-lucide-package-check',
    segments: ['retail'],
    eventName: 'deal_won',
    translation: 'RETAIL_ORDER',
  }),
  segmentTaskTemplate({
    key: 'unanswered_proposal',
    icon: 'i-lucide-clock-alert',
    segments: ['services', 'sales'],
    eventName: 'proposal_unanswered',
    translation: 'UNANSWERED_PROPOSAL',
  }),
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
    // Starts only when a deal reaches the proposal stage, picked by name on apply.
    stagePattern: /propost/i,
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
      askWithButtons(t, 'CRM.AUTOMATIONS.TEMPLATES.QUALIFY.ASK', 'orcamento', [
        { titleKey: 'CRM.AUTOMATIONS.TEMPLATES.QUALIFY.LOW', value: 'baixo' },
        { titleKey: 'CRM.AUTOMATIONS.TEMPLATES.QUALIFY.MID', value: 'medio' },
        { titleKey: 'CRM.AUTOMATIONS.TEMPLATES.QUALIFY.HIGH', value: 'alto' },
      ]),
      messageFrom(t, 'CRM.AUTOMATIONS.TEMPLATES.QUALIFY.FOLLOWUP'),
      ifAnswer(
        'orcamento',
        'alto',
        [
          actionFor('add_label', [
            t('CRM.AUTOMATIONS.TEMPLATES.QUALIFY.LABEL_HOT'),
          ]),
        ],
        [
          actionFor('add_label', [
            t('CRM.AUTOMATIONS.TEMPLATES.QUALIFY.LABEL_NURTURE'),
          ]),
        ]
      ),
      buildEndStep(),
    ],
  },
  {
    key: 'after_sale',
    icon: 'i-lucide-party-popper',
    titleKey: 'CRM.AUTOMATIONS.TEMPLATES.AFTER_SALE.TITLE',
    subtitleKey: 'CRM.AUTOMATIONS.TEMPLATES.AFTER_SALE.SUBTITLE',
    nameKey: 'CRM.AUTOMATIONS.TEMPLATES.AFTER_SALE.NAME',
    eventName: 'deal_won',
    build: t => [
      messageFrom(
        t,
        'CRM.AUTOMATIONS.TEMPLATES.AFTER_SALE.MESSAGE',
        CONTACT_FIRST_NAME
      ),
      buildWaitStep(4320),
      buildSurveyStep(),
      buildEndStep(),
    ],
  },
  {
    key: 'win_back',
    icon: 'i-lucide-rotate-ccw',
    titleKey: 'CRM.AUTOMATIONS.TEMPLATES.WIN_BACK.TITLE',
    subtitleKey: 'CRM.AUTOMATIONS.TEMPLATES.WIN_BACK.SUBTITLE',
    nameKey: 'CRM.AUTOMATIONS.TEMPLATES.WIN_BACK.NAME',
    eventName: 'deal_lost',
    build: t => [
      buildWaitStep(43200),
      messageFrom(
        t,
        'CRM.AUTOMATIONS.TEMPLATES.WIN_BACK.MESSAGE',
        CONTACT_FIRST_NAME
      ),
      actionFor('create_task', [t('CRM.AUTOMATIONS.TEMPLATES.WIN_BACK.TASK')]),
      buildEndStep(),
    ],
  },
];
