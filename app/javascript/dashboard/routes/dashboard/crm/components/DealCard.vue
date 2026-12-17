<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Avatar from 'dashboard/components-next/avatar/Avatar.vue';
import DealStatusBadge from './DealStatusBadge.vue';
import {
  formatDealDate,
  formatDealValue,
} from 'dashboard/helper/crm/dealFormatters';
import {
  dealCardInsights,
  shortCardDate,
} from 'dashboard/helper/crm/dealCardInsights';
import { CRM_DEAL_STATUSES } from 'dashboard/helper/crm/constants';
import { getInboxIconByType } from 'dashboard/helper/inbox';
import { dynamicTime } from 'shared/helpers/timeHelper';

const props = defineProps({
  deal: { type: Object, required: true },
  // Moved to another stage by an automation (not by this person's drag) since
  // the board was last loaded: marked so the change is noticed.
  isAutoMoved: { type: Boolean, default: false },
});

const emit = defineEmits(['click']);

const { t } = useI18n();

const contactName = computed(
  () => props.deal.contact?.name || props.deal.contact?.email || ''
);
const companyName = computed(() => props.deal.company?.name || '');
const assignee = computed(() => props.deal.assignee || null);
const isClosed = computed(() => props.deal.status !== CRM_DEAL_STATUSES.OPEN);
const insights = computed(() => dealCardInsights(props.deal));

const secondaryLine = computed(() =>
  [contactName.value, companyName.value].filter(Boolean).join(' · ')
);

const TASK_STYLES = {
  overdue: 'text-n-ruby-11 bg-n-ruby-2',
  today: 'text-n-amber-11 bg-n-amber-2',
  upcoming: 'text-n-slate-11 bg-n-alpha-1',
};

const taskLabel = computed(() => {
  const { nextTaskState, nextTaskDueAt } = insights.value;
  if (nextTaskState === 'overdue') return t('CRM.CARD.TASK_OVERDUE');
  if (nextTaskState === 'today') return t('CRM.CARD.TASK_TODAY');
  return shortCardDate(nextTaskDueAt);
});

// "WhatsApp icon · há 2 horas": where the lead talks and how fresh it is.
const lastConversation = computed(() => insights.value.lastConversation);
const channelIcon = computed(() =>
  lastConversation.value
    ? getInboxIconByType(lastConversation.value.channelType, null, 'line')
    : ''
);
const lastActivityLabel = computed(() =>
  dynamicTime(lastConversation.value?.lastActivityAt)
);

const stageAgeLabel = computed(() => {
  const days = insights.value.daysInStage;
  if (days === null) return '';
  return days === 0
    ? t('CRM.CARD.IN_STAGE_TODAY')
    : t('CRM.CARD.IN_STAGE_DAYS', { count: days }, days);
});
</script>

<template>
  <article
    role="button"
    tabindex="0"
    :aria-label="deal.name"
    class="flex flex-col gap-1.5 px-3 py-2.5 transition-colors duration-150 border rounded-lg cursor-pointer bg-n-solid-1 hover:border-n-slate-7 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-1 focus-visible:outline-n-brand"
    :class="[
      { 'crm-deal-locked': isClosed },
      isAutoMoved
        ? 'border-n-brand ring-2 ring-n-brand/15'
        : insights.isStalled
          ? 'border-n-amber-6'
          : 'border-n-weak',
    ]"
    @click="emit('click', deal)"
    @keydown.enter.prevent="emit('click', deal)"
    @keydown.space.prevent="emit('click', deal)"
  >
    <div class="flex items-start justify-between gap-2">
      <p class="mb-0 text-sm font-medium text-n-slate-12 line-clamp-2">
        {{ deal.name }}
      </p>
      <DealStatusBadge v-if="isClosed" :status="deal.status" />
    </div>
    <p v-if="secondaryLine" class="mb-0 text-xs truncate text-n-slate-11">
      {{ secondaryLine }}
    </p>
    <div class="flex items-center justify-between gap-2">
      <span
        class="text-sm font-semibold tracking-tight tabular-nums text-n-slate-12"
      >
        {{ formatDealValue(deal.value, deal.currency) }}
      </span>
      <Avatar
        v-if="assignee"
        :name="assignee.name"
        :src="assignee.thumbnail"
        :size="20"
        rounded-full
        hide-offline-status
      />
    </div>

    <p
      v-if="insights.nextTaskTitle && insights.nextTaskState !== 'none'"
      class="flex items-center gap-1.5 px-2 py-1 mb-0 text-xs rounded-md"
      :class="TASK_STYLES[insights.nextTaskState]"
    >
      <span class="i-lucide-calendar-check size-3.5 shrink-0" />
      <span class="truncate">{{ insights.nextTaskTitle }}</span>
      <span class="ml-auto font-medium shrink-0">{{ taskLabel }}</span>
    </p>
    <p
      v-else-if="insights.needsNextStep"
      class="flex items-center gap-1.5 mb-0 text-xs text-n-amber-11"
    >
      <span class="i-lucide-circle-alert size-3.5 shrink-0" />
      {{ t('CRM.CARD.NO_NEXT_STEP') }}
    </p>

    <div
      class="flex flex-wrap items-center gap-x-3 gap-y-1 text-xs text-n-slate-10"
    >
      <span
        v-if="stageAgeLabel"
        class="flex items-center gap-1"
        :class="{ 'text-n-amber-11 font-medium': insights.isStalled }"
        :title="insights.isStalled ? t('CRM.CARD.STALLED_HINT') : ''"
      >
        <span class="i-lucide-hourglass size-3" />
        {{ stageAgeLabel }}
      </span>
      <span
        v-if="deal.expectedCloseDate"
        class="flex items-center gap-1"
        :class="{ 'text-n-ruby-11 font-medium': insights.closeDatePast }"
      >
        <span class="i-lucide-flag size-3" />
        {{ shortCardDate(deal.expectedCloseDate) }}
      </span>
      <span
        v-if="lastConversation"
        class="flex items-center gap-1"
        :title="t('CRM.CARD.LAST_CONVERSATION')"
      >
        <span :class="channelIcon" class="size-3" />
        {{ lastActivityLabel }}
      </span>
      <span
        v-if="!stageAgeLabel && !deal.expectedCloseDate && !lastConversation"
        class="flex items-center gap-1"
      >
        {{ formatDealDate(deal.updatedAt) }}
      </span>
    </div>
  </article>
</template>
