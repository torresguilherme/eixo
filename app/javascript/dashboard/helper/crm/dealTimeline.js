// How each deal timeline event (CrmPipeline::Deals::TimelineService) reads:
// an icon, one sentence, an optional detail line and an optional link.
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';
import { getInboxIconByType } from 'dashboard/helper/inbox';

export const TIMELINE_FILTERS = [
  'all',
  'conversations',
  'sales',
  'finance',
  'automations',
];

const money = (amount, currency) => formatDealValue(amount, currency || 'BRL');

const stageChange = (data, t) => {
  if (data.status === 'won') {
    return {
      icon: 'i-lucide-trophy',
      tone: 'teal',
      text: t('CRM.TIMELINE.WON'),
    };
  }
  if (data.status === 'lost') {
    return {
      icon: 'i-lucide-circle-x',
      tone: 'ruby',
      text: t('CRM.TIMELINE.LOST'),
    };
  }
  if (data.fromStatus && data.fromStatus !== 'open') {
    return {
      icon: 'i-lucide-rotate-ccw',
      text: t('CRM.TIMELINE.REOPENED', { to: data.to || '' }),
    };
  }
  return {
    icon: 'i-lucide-git-branch',
    text: t('CRM.TIMELINE.STAGE_CHANGED', {
      from: data.from || '—',
      to: data.to || '—',
    }),
  };
};

const PROPOSAL_KEYS = {
  proposal_created: ['i-lucide-file-plus', 'PROPOSAL_CREATED', null],
  proposal_sent: ['i-lucide-send', 'PROPOSAL_SENT', null],
  proposal_accepted: ['i-lucide-file-check', 'PROPOSAL_ACCEPTED', 'teal'],
  proposal_rejected: ['i-lucide-file-x', 'PROPOSAL_REJECTED', 'ruby'],
};

const AUTOMATION_STATUS = {
  completed: 'AUTOMATION_COMPLETED',
  skipped: 'AUTOMATION_SKIPPED',
  running: 'AUTOMATION_RUNNING',
  waiting: 'AUTOMATION_RUNNING',
};

// => { icon, tone, text, detail, link: { name, params } | null }
export const describeTimelineEvent = (event, t) => {
  const data = event.data || {};
  const by = data.by ? t('CRM.TIMELINE.BY', { name: data.by }) : '';

  switch (event.kind) {
    case 'deal_created':
      return {
        icon: 'i-lucide-circle-plus',
        text: t('CRM.TIMELINE.DEAL_CREATED'),
        detail: data.source
          ? t('CRM.TIMELINE.SOURCE', { source: data.source })
          : '',
      };
    case 'stage_changed':
      return {
        ...stageChange(data, t),
        detail: [by, data.note].filter(Boolean).join(' · '),
      };
    case 'task_created':
      return {
        icon: 'i-lucide-list-plus',
        text: t('CRM.TIMELINE.TASK_CREATED', { title: data.title }),
      };
    case 'task_completed':
      return {
        icon: 'i-lucide-circle-check',
        tone: 'teal',
        text: t('CRM.TIMELINE.TASK_COMPLETED', { title: data.title }),
      };
    case 'conversation_linked':
    case 'last_message': {
      const link = {
        name: 'inbox_conversation',
        params: { conversation_id: data.id },
      };
      if (event.kind === 'conversation_linked') {
        return {
          icon: getInboxIconByType(data.channelType, null, 'line'),
          text: t('CRM.TIMELINE.CONVERSATION_LINKED', { id: data.id }),
          detail: data.inbox || '',
          link,
        };
      }
      return {
        icon: data.incoming
          ? 'i-lucide-message-circle'
          : 'i-lucide-message-circle-reply',
        text: data.incoming
          ? t('CRM.TIMELINE.CUSTOMER_WROTE')
          : t('CRM.TIMELINE.TEAM_REPLIED'),
        detail: data.preview || '',
        link,
      };
    }
    case 'proposal_created':
    case 'proposal_sent':
    case 'proposal_accepted':
    case 'proposal_rejected': {
      const [icon, key, tone] = PROPOSAL_KEYS[event.kind];
      return {
        icon,
        tone,
        text: t(`CRM.TIMELINE.${key}`, { number: data.number || data.title }),
        detail: money(data.total, data.currency),
        link: {
          name: 'proposal_detail_index',
          params: { proposalId: data.id },
        },
      };
    }
    case 'pix_created':
      return {
        icon: 'i-lucide-qr-code',
        text: t('CRM.TIMELINE.PIX_CREATED', { amount: money(data.amount) }),
        detail: data.description || '',
        link: { name: 'pix_detail_index', params: { chargeId: data.id } },
      };
    case 'pix_paid':
      return {
        icon: 'i-lucide-badge-check',
        tone: 'teal',
        text: t('CRM.TIMELINE.PIX_PAID', { amount: money(data.amount) }),
        link: { name: 'pix_detail_index', params: { chargeId: data.id } },
      };
    case 'finance_recorded':
      return {
        icon: 'i-lucide-wallet',
        text: t('CRM.TIMELINE.FINANCE_RECORDED', {
          amount: money(data.amount),
        }),
        detail: data.description || '',
        link: {
          name: 'finance_transaction_index',
          params: { transactionId: data.id },
        },
      };
    case 'automation_run':
      return {
        icon: 'i-lucide-bot',
        tone: data.status === 'skipped' ? 'amber' : null,
        text: t(
          `CRM.TIMELINE.${AUTOMATION_STATUS[data.status] || 'AUTOMATION_RUNNING'}`,
          { flow: data.flow || '' }
        ),
        detail: data.skipReason
          ? t('CRM.TIMELINE.SKIP_REASON', { reason: data.skipReason })
          : '',
      };
    default:
      return { icon: 'i-lucide-dot', text: event.kind };
  }
};
