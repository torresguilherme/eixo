// Starting texts for a new agent, so the company edits instead of writing
// from a blank page.
export const buildBusinessDescription = (t, account) => {
  const lines = [t('AI_AGENT.DEFAULTS.ABOUT', { name: account?.name || '' })];
  const website = account?.custom_attributes?.website;
  if (website) lines.push(t('AI_AGENT.DEFAULTS.WEBSITE', { website }));
  return lines.join('\n');
};

// Mirrors AiAgents::Rules on the server.
export const RULES = [
  'one_question',
  'qualify_lead',
  'handoff_purchase',
  'handoff_discount',
  'handoff_complaint',
  'schedule_collect',
  'catalog_prices_only',
  'no_payment_confirmation',
  'no_competitors',
  'out_of_hours_notice',
  'no_medical_advice',
];
export const DEFAULT_RULES = [
  'one_question',
  'handoff_discount',
  'handoff_complaint',
  'no_payment_confirmation',
];
export const TONES = ['friendly', 'formal', 'casual'];
export const LENGTHS = ['short', 'medium', 'detailed'];
export const EMOJI_MODES = ['never', 'moderate', 'natural'];
// When the agent asks the customer's name (AiAgents::Rules::NAME_TIMINGS).
export const NAME_TIMINGS = ['when_useful', 'early', 'never'];
export const PROFILE_FIELDS = [
  'address',
  'serviceArea',
  'paymentMethods',
  'deliveryInfo',
  'extraContact',
];
export const FAQ_LIMIT = 30;

// Agents saved before the three emoji modes had an on/off switch.
export const withEmojiMode = (settings = {}) => {
  const { useEmojis, ...rest } = settings;
  if (rest.emojiMode) return rest;
  return { ...rest, emojiMode: useEmojis === false ? 'never' : 'moderate' };
};

export const newSettings = () => ({
  businessType: '',
  address: '',
  serviceArea: '',
  paymentMethods: '',
  deliveryInfo: '',
  extraContact: '',
  tone: 'friendly',
  replyLength: 'short',
  emojiMode: 'moderate',
  nameTiming: 'when_useful',
  resumeAfterClose: false,
  rules: [...DEFAULT_RULES],
  faq: [],
});

// Ready-made starting points by kind of business: the texts live in the
// locale files (AI_AGENT.TEMPLATES.<key>), the choices here.
export const TEMPLATES = [
  {
    key: 'store',
    icon: 'i-lucide-store',
    tone: 'friendly',
    replyLength: 'short',
    emojiMode: 'moderate',
    rules: [
      'one_question',
      'handoff_purchase',
      'handoff_discount',
      'handoff_complaint',
      'catalog_prices_only',
      'no_payment_confirmation',
    ],
  },
  {
    key: 'food',
    icon: 'i-lucide-utensils',
    tone: 'casual',
    replyLength: 'short',
    emojiMode: 'moderate',
    rules: [
      'one_question',
      'handoff_purchase',
      'handoff_complaint',
      'catalog_prices_only',
      'no_payment_confirmation',
      'out_of_hours_notice',
    ],
  },
  {
    key: 'health',
    icon: 'i-lucide-stethoscope',
    tone: 'formal',
    replyLength: 'short',
    emojiMode: 'never',
    rules: [
      'one_question',
      'schedule_collect',
      'no_medical_advice',
      'handoff_complaint',
      'no_payment_confirmation',
    ],
  },
  {
    key: 'beauty',
    icon: 'i-lucide-scissors',
    tone: 'friendly',
    replyLength: 'short',
    emojiMode: 'moderate',
    rules: [
      'one_question',
      'schedule_collect',
      'handoff_discount',
      'handoff_complaint',
    ],
  },
  {
    key: 'services',
    icon: 'i-lucide-wrench',
    tone: 'friendly',
    replyLength: 'short',
    emojiMode: 'never',
    rules: [
      'one_question',
      'qualify_lead',
      'handoff_discount',
      'handoff_complaint',
      'no_payment_confirmation',
    ],
  },
  {
    key: 'real_estate',
    icon: 'i-lucide-house',
    tone: 'formal',
    replyLength: 'medium',
    emojiMode: 'never',
    rules: [
      'qualify_lead',
      'schedule_collect',
      'handoff_discount',
      'no_competitors',
    ],
  },
  {
    key: 'education',
    icon: 'i-lucide-graduation-cap',
    tone: 'friendly',
    replyLength: 'medium',
    emojiMode: 'moderate',
    rules: [
      'one_question',
      'qualify_lead',
      'handoff_purchase',
      'handoff_discount',
    ],
  },
  {
    key: 'fitness',
    icon: 'i-lucide-dumbbell',
    tone: 'casual',
    replyLength: 'short',
    emojiMode: 'moderate',
    rules: [
      'one_question',
      'schedule_collect',
      'handoff_purchase',
      'handoff_discount',
    ],
  },
];

// The form with a template applied: its texts, questions, tone and rules.
// What the company already filled in its profile fields is kept.
export const applyTemplate = (t, form, template, account) => {
  const base = `AI_AGENT.TEMPLATES.${template.key}`;
  const faq = [1, 2, 3].map(n => ({
    question: t(`${base}.FAQ_${n}_Q`),
    answer: t(`${base}.FAQ_${n}_A`),
  }));
  const website = account?.custom_attributes?.website;
  const about = [t(`${base}.ABOUT`, { name: account?.name || '' })];
  if (website) about.push(t('AI_AGENT.DEFAULTS.WEBSITE', { website }));
  return {
    ...form,
    businessDescription: about.join('\n'),
    instructions: t(`${base}.INSTRUCTIONS`),
    settings: {
      ...newSettings(),
      ...(form.settings || {}),
      businessType: template.key,
      tone: template.tone,
      replyLength: template.replyLength,
      emojiMode: template.emojiMode,
      rules: [...template.rules],
      faq,
    },
  };
};

// Parts like "[prazo]" left for the company to fill in.
export const countBrackets = form =>
  [
    form.businessDescription,
    form.instructions,
    ...(form.settings?.faq || []).flatMap(item => [item.question, item.answer]),
  ]
    .join('\n')
    .match(/\[[^\]\n]{1,80}\]/g)?.length || 0;

export const newAgent = (t, account, inboxId) => ({
  id: null,
  inboxId: inboxId ? Number(inboxId) : null,
  enabled: false,
  name: t('AI_AGENT.DEFAULTS.NAME'),
  schedule: 'always',
  businessDescription: buildBusinessDescription(t, account),
  instructions: '',
  handoffMessage: '',
  useCatalog: true,
  settings: newSettings(),
});

// The inboxes an agent makes most sense on come first: WhatsApp, then the
// other messaging channels. E-mail is left out (the agent writes chat-style).
const CHANNEL_ORDER = {
  'Channel::Whatsapp': 0,
  'Channel::Api': 1,
  'Channel::Telegram': 2,
  'Channel::FacebookPage': 2,
  'Channel::Instagram': 2,
  'Channel::WebWidget': 3,
};

export const agentInboxes = inboxes =>
  (inboxes || [])
    .filter(inbox => inbox.channel_type !== 'Channel::Email')
    .sort(
      (a, b) =>
        (CHANNEL_ORDER[a.channel_type] ?? 4) -
          (CHANNEL_ORDER[b.channel_type] ?? 4) || a.id - b.id
    );
