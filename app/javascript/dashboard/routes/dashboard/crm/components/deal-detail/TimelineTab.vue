<script setup>
import { interfaceLocale } from 'dashboard/helper/interfaceLocale';
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import camelcaseKeys from 'camelcase-keys';
import { useAccount } from 'dashboard/composables/useAccount';
import { useFinanceAccess } from 'dashboard/composables/useFinanceAccess';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import {
  TIMELINE_FILTERS,
  describeTimelineEvent,
} from 'dashboard/helper/crm/dealTimeline';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import DealAiSummary from './DealAiSummary.vue';

// The deal's whole story in one list (conversations, sale, money, robots),
// newest first, grouped by day and filterable by area.
const props = defineProps({
  deal: { type: Object, required: true },
});

const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const { canViewFinance } = useFinanceAccess();
// An entry can be listed for who may not open Finance: then it is only text.
const canOpen = link =>
  link && (link.name !== 'finance_transaction_index' || canViewFinance.value);

const events = ref([]);
const isLoading = ref(false);
const hasError = ref(false);
const filter = ref('all');

const TONES = {
  teal: 'bg-n-teal-3 text-n-teal-11',
  ruby: 'bg-n-ruby-3 text-n-ruby-11',
  amber: 'bg-n-amber-3 text-n-amber-11',
};

const FILTER_KEYS = {
  all: 'CRM.TIMELINE.FILTERS.ALL',
  conversations: 'CRM.TIMELINE.FILTERS.CONVERSATIONS',
  sales: 'CRM.TIMELINE.FILTERS.SALES',
  finance: 'CRM.TIMELINE.FILTERS.FINANCE',
  automations: 'CRM.TIMELINE.FILTERS.AUTOMATIONS',
};

const counts = computed(() =>
  events.value.reduce(
    (acc, event) => ({
      ...acc,
      [event.category]: (acc[event.category] || 0) + 1,
    }),
    { all: events.value.length }
  )
);

const dayLabel = at =>
  new Date(at * 1000).toLocaleDateString(interfaceLocale(), {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
  });

const timeLabel = at =>
  new Date(at * 1000).toLocaleTimeString(interfaceLocale(), {
    hour: '2-digit',
    minute: '2-digit',
  });

// [{ day, items: [{ key, at, view }] }]
const groups = computed(() => {
  const visible = events.value.filter(
    event => filter.value === 'all' || event.category === filter.value
  );
  const byDay = [];
  visible.forEach((event, index) => {
    const day = dayLabel(event.at);
    let group = byDay[byDay.length - 1];
    if (!group || group.day !== day) {
      group = { day, items: [] };
      byDay.push(group);
    }
    const view = describeTimelineEvent(event, t);
    group.items.push({
      key: `${event.kind}-${event.at}-${index}`,
      at: event.at,
      view,
      to: canOpen(view.link)
        ? accountScopedRoute(view.link.name, view.link.params)
        : null,
    });
  });
  return byDay;
});

const load = async () => {
  isLoading.value = true;
  hasError.value = false;
  try {
    const { data } = await CrmDealsAPI.timeline(props.deal.id);
    events.value = camelcaseKeys(data.payload || [], { deep: true });
  } catch {
    hasError.value = true;
  } finally {
    isLoading.value = false;
  }
};

watch(() => [props.deal.id, props.deal.updatedAt], load, { immediate: true });
</script>

<template>
  <section class="flex flex-col gap-4">
    <DealAiSummary :deal-id="deal.id" />
    <div
      class="flex flex-wrap gap-1.5"
      role="tablist"
      :aria-label="t('CRM.TIMELINE.FILTERS.LABEL')"
    >
      <button
        v-for="key in TIMELINE_FILTERS"
        :key="key"
        type="button"
        role="tab"
        :aria-selected="filter === key"
        class="inline-flex items-center gap-1.5 h-7 px-2.5 text-xs font-medium rounded-full transition-colors"
        :class="
          filter === key
            ? 'bg-n-slate-12 text-n-slate-1'
            : 'bg-n-alpha-1 text-n-slate-11 hover:bg-n-alpha-2'
        "
        @click="filter = key"
      >
        {{ t(FILTER_KEYS[key]) }}
        <span class="tabular-nums opacity-70">{{ counts[key] || 0 }}</span>
      </button>
    </div>

    <div v-if="isLoading && !events.length" class="flex justify-center py-8">
      <Spinner />
    </div>
    <p v-else-if="hasError" class="mb-0 text-sm text-n-ruby-11">
      {{ t('CRM.TIMELINE.LOAD_ERROR') }}
    </p>
    <p v-else-if="!groups.length" class="mb-0 text-sm text-n-slate-11">
      {{ t('CRM.TIMELINE.EMPTY') }}
    </p>

    <div v-for="group in groups" :key="group.day" class="flex flex-col">
      <h4
        class="mb-2 text-xs font-medium tracking-wide uppercase text-n-slate-10"
      >
        {{ group.day }}
      </h4>
      <ol class="relative m-0 list-none ps-0">
        <li
          v-for="item in group.items"
          :key="item.key"
          class="relative flex gap-3 pb-4 last:pb-2 before:absolute before:start-[13px] before:top-7 before:bottom-0 before:w-px before:bg-n-weak last:before:hidden"
        >
          <span
            class="flex items-center justify-center rounded-full size-7 shrink-0"
            :class="TONES[item.view.tone] || 'bg-n-alpha-2 text-n-slate-11'"
          >
            <span :class="item.view.icon" class="size-3.5" />
          </span>
          <div class="flex flex-col min-w-0 gap-0.5 pt-1">
            <p class="mb-0 text-sm text-n-slate-12">
              <router-link
                v-if="item.to"
                :to="item.to"
                class="hover:underline text-n-slate-12"
              >
                {{ item.view.text }}
              </router-link>
              <template v-else>{{ item.view.text }}</template>
              <span class="ms-2 text-xs tabular-nums text-n-slate-10">
                {{ timeLabel(item.at) }}
              </span>
            </p>
            <p
              v-if="item.view.detail"
              class="mb-0 text-xs text-n-slate-11 line-clamp-2"
            >
              {{ item.view.detail }}
            </p>
          </div>
        </li>
      </ol>
    </div>
  </section>
</template>
