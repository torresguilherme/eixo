// Ready-made pipelines for the empty funnel, by kind of business. Names and
// descriptions are i18n keys; probabilities follow each stage's chance of
// closing, as in the usual CRM templates.
const WON = { stageType: 'won', probability: 100, color: '#16A34A' };
const LOST = { stageType: 'lost', probability: 0, color: '#DC2626' };

const stage = (key, probability, color) => ({
  key,
  stageType: 'open',
  probability,
  color,
});

export const PIPELINE_TEMPLATES = [
  {
    id: 'sales',
    icon: 'i-lucide-handshake',
    stages: [
      stage('NEW_LEAD', 10, '#64748B'),
      stage('CONTACTED', 20, '#3B82F6'),
      stage('QUALIFIED', 40, '#6366F1'),
      stage('PROPOSAL', 60, '#8B5CF6'),
      stage('NEGOTIATION', 80, '#F59E0B'),
    ],
  },
  {
    id: 'services',
    icon: 'i-lucide-briefcase',
    stages: [
      stage('REQUEST', 10, '#64748B'),
      stage('DIAGNOSIS', 30, '#3B82F6'),
      stage('QUOTE_SENT', 50, '#8B5CF6'),
      stage('FOLLOW_UP', 70, '#F59E0B'),
    ],
  },
  {
    id: 'retail',
    icon: 'i-lucide-shopping-bag',
    stages: [
      stage('INTEREST', 20, '#64748B'),
      stage('QUOTE_SENT', 50, '#3B82F6'),
      stage('AWAITING_PAYMENT', 80, '#F59E0B'),
    ],
  },
  {
    id: 'appointments',
    icon: 'i-lucide-calendar-heart',
    stages: [
      stage('NEW_LEAD', 10, '#64748B'),
      stage('SCHEDULING', 40, '#3B82F6'),
      stage('SCHEDULED', 70, '#8B5CF6'),
      stage('ATTENDED', 90, '#F59E0B'),
    ],
  },
];

// The stages to create, with the won/lost ends every pipeline needs.
export const templateStages = (template, t) => [
  ...template.stages.map(({ key, ...rest }) => ({
    ...rest,
    name: t(`CRM.TEMPLATES.STAGES.${key}`),
  })),
  { ...WON, name: t('CRM.TEMPLATES.STAGES.WON') },
  { ...LOST, name: t('CRM.TEMPLATES.STAGES.LOST') },
];
