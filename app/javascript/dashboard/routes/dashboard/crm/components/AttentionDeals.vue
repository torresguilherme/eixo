<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';
import { dealCardInsights } from 'dashboard/helper/crm/dealCardInsights';

// The open deals that need someone now: overdue task, no next step, stalled in
// the stage or past the expected close date. The most urgent come first.
const props = defineProps({
  deals: { type: Array, default: () => [] },
  limit: { type: Number, default: 6 },
});
const emit = defineEmits(['open']);

const { t } = useI18n();

const REASONS = [
  {
    key: 'overdue',
    icon: 'i-lucide-calendar-x',
    tone: 'text-n-ruby-11',
    test: i => i.nextTaskState === 'overdue',
  },
  {
    key: 'close_date',
    icon: 'i-lucide-flag',
    tone: 'text-n-ruby-11',
    test: i => i.closeDatePast,
  },
  {
    key: 'no_next_step',
    icon: 'i-lucide-circle-alert',
    tone: 'text-n-amber-11',
    test: i => i.needsNextStep,
  },
  {
    key: 'stalled',
    icon: 'i-lucide-hourglass',
    tone: 'text-n-amber-11',
    test: i => i.isStalled,
  },
];

const items = computed(() =>
  props.deals
    .filter(deal => deal.status === 'open')
    .map(deal => {
      const insights = dealCardInsights(deal);
      const rank = REASONS.findIndex(reason => reason.test(insights));
      return { deal, insights, rank, reason: REASONS[rank] };
    })
    .filter(item => item.rank >= 0)
    .sort((a, b) => a.rank - b.rank || b.deal.value - a.deal.value)
);
const visible = computed(() => items.value.slice(0, props.limit));

const reasonText = item =>
  t(`CRM.OVERVIEW.ATTENTION.REASONS.${item.reason.key.toUpperCase()}`, {
    task: item.insights.nextTaskTitle,
    days: item.insights.daysInStage,
  });
</script>

<template>
  <section class="p-6 border rounded-xl border-n-weak bg-n-solid-1">
    <header class="flex items-center justify-between gap-2 mb-4">
      <h3
        class="flex items-center gap-2 mb-0 text-base font-medium text-n-slate-12"
      >
        <span class="i-lucide-bell-ring size-4 text-n-amber-11" />
        {{ t('CRM.OVERVIEW.ATTENTION.TITLE') }}
      </h3>
      <span v-if="items.length" class="text-xs text-n-slate-10">
        {{
          t(
            'CRM.OVERVIEW.ATTENTION.COUNT',
            { count: items.length },
            items.length
          )
        }}
      </span>
    </header>
    <p
      v-if="!items.length"
      class="flex items-center gap-2 mb-0 text-sm text-n-slate-11"
    >
      <span class="i-lucide-circle-check size-4 text-n-teal-10" />
      {{ t('CRM.OVERVIEW.ATTENTION.EMPTY') }}
    </p>
    <ul v-else class="flex flex-col gap-1 m-0 -mx-2 list-none">
      <li v-for="item in visible" :key="item.deal.id">
        <button
          type="button"
          class="flex items-center w-full gap-3 px-2 py-2 text-left rounded-lg hover:bg-n-alpha-1"
          @click="emit('open', item.deal)"
        >
          <span
            :class="[item.reason.icon, item.reason.tone]"
            class="size-4 shrink-0"
          />
          <span class="flex flex-col flex-1 min-w-0">
            <span class="text-sm font-medium truncate text-n-slate-12">
              {{ item.deal.name }}
            </span>
            <span class="text-xs truncate" :class="item.reason.tone">
              {{ reasonText(item) }}
            </span>
          </span>
          <span class="text-sm shrink-0 text-n-slate-11">
            {{ formatDealValue(item.deal.value, item.deal.currency) }}
          </span>
        </button>
      </li>
    </ul>
  </section>
</template>
