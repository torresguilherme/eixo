<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import {
  DEFAULT_DEAL_CURRENCY,
  STAGE_COLOR_FALLBACK,
} from 'dashboard/helper/crm/constants';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';
import { formatPixCurrency } from 'dashboard/helper/pix/constants';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import PixReceiptsAPI from 'dashboard/api/finance/pixReceipts';
import HomeCard from './HomeCard.vue';
import HomeEmptyState from './HomeEmptyState.vue';

const props = defineProps({
  summary: { type: Object, default: null },
  pipeline: { type: Object, default: null },
  accountId: { type: [Number, String], required: true },
  isAdmin: { type: Boolean, default: false },
  showPixSummary: { type: Boolean, default: false },
});

const { t } = useI18n();
const pixSummary = ref(null);
const { run, abort } = useAbortableRequest();

watch(
  [() => props.showPixSummary, () => props.accountId],
  async ([enabled]) => {
    pixSummary.value = null;
    if (!enabled) {
      abort();
      return;
    }
    try {
      const response = await run(signal => PixReceiptsAPI.summary({ signal }));
      if (response?.data.payload) pixSummary.value = response.data.payload;
    } catch {
      // Pipeline figures remain available when Finance is unavailable.
    }
  },
  { immediate: true }
);

const currency = computed(
  () => props.summary?.currency || DEFAULT_DEAL_CURRENCY
);
const money = value => formatDealValue(value, currency.value);

// One row per stage of the pipeline, in pipeline order, with the deal count
// and value the summary reports for it.
const stageRows = computed(() => {
  const breakdown = props.summary?.stageBreakdown || [];
  const stages = props.pipeline?.pipelineStages || [];
  const max = Math.max(1, ...breakdown.map(row => Number(row.count) || 0));
  return stages.map(stage => {
    const row = breakdown.find(item => item.pipelineStageId === stage.id);
    const count = Number(row?.count) || 0;
    return {
      id: stage.id,
      name: stage.name,
      color: stage.color || STAGE_COLOR_FALLBACK,
      count,
      value: Number(row?.value) || 0,
      width: `${Math.max(count ? 6 : 0, (count / max) * 100)}%`,
    };
  });
});

const hasDeals = computed(() => (props.summary?.totalCount || 0) > 0);
</script>

<template>
  <HomeCard
    :title="t('HOME.PIPELINE.TITLE')"
    icon="i-lucide-kanban-square"
    :action-label="pipeline ? t('HOME.PIPELINE.OPEN') : ''"
    :action-to="{ name: 'crm_pipeline_index', params: { accountId } }"
  >
    <HomeEmptyState
      v-if="!pipeline"
      icon="i-lucide-target"
      :title="t('HOME.PIPELINE.NO_PIPELINE_TITLE')"
      :description="t('HOME.PIPELINE.NO_PIPELINE_DESCRIPTION')"
      :action-label="isAdmin ? t('HOME.PIPELINE.CREATE_PIPELINE') : ''"
      :action-to="{ name: 'crm_pipeline_index', params: { accountId } }"
    />
    <template v-else>
      <dl
        class="grid grid-cols-2 mb-4 border rounded-lg sm:grid-cols-4 border-n-weak sm:divide-x divide-n-weak"
      >
        <div class="px-3 py-2.5">
          <dt class="text-xs text-n-slate-11">
            {{ t('HOME.PIPELINE.OPEN_DEALS') }}
          </dt>
          <dd class="mb-0 text-lg font-semibold tabular-nums text-n-slate-12">
            {{ summary?.openCount || 0 }}
          </dd>
        </div>
        <div class="px-3 py-2.5">
          <dt class="text-xs text-n-slate-11">
            {{ t('HOME.PIPELINE.OPEN_VALUE') }}
          </dt>
          <dd
            class="mb-0 text-lg font-semibold tabular-nums truncate text-n-slate-12"
          >
            {{ money(summary?.openValue) }}
          </dd>
        </div>
        <div class="px-3 py-2.5">
          <dt class="text-xs text-n-slate-11">
            {{ t('HOME.PIPELINE.WON_VALUE') }}
          </dt>
          <dd
            class="mb-0 text-lg font-semibold tabular-nums truncate text-n-teal-11"
          >
            {{ money(summary?.wonValue) }}
          </dd>
        </div>
        <div class="px-3 py-2.5">
          <dt class="text-xs text-n-slate-11">
            {{ t('HOME.PIPELINE.WIN_RATE') }}
          </dt>
          <dd class="mb-0 text-lg font-semibold tabular-nums text-n-slate-12">
            {{ Math.round(summary?.winRate || 0) }}%
          </dd>
        </div>
      </dl>

      <ul v-if="hasDeals" class="list-none flex flex-col gap-2">
        <li
          v-for="row in stageRows"
          :key="row.id"
          class="grid items-center grid-cols-[8rem_1fr_auto] gap-3"
        >
          <span class="text-xs truncate text-n-slate-11">{{ row.name }}</span>
          <span class="h-2 overflow-hidden rounded-full bg-n-alpha-2">
            <span
              class="block h-full rounded-full"
              :style="{ width: row.width, background: row.color }"
            />
          </span>
          <span class="text-xs tabular-nums text-n-slate-12">
            {{ row.count }}
          </span>
        </li>
      </ul>
      <HomeEmptyState
        v-else
        icon="i-lucide-hand-coins"
        :title="t('HOME.PIPELINE.NO_DEALS_TITLE')"
        :description="t('HOME.PIPELINE.NO_DEALS_DESCRIPTION')"
        :action-label="t('HOME.PIPELINE.CREATE_DEAL')"
        :action-to="{ name: 'crm_pipeline_index', params: { accountId } }"
      />
    </template>
    <section v-if="pixSummary" class="pt-4 mt-4 border-t border-n-weak">
      <div class="flex flex-wrap items-center justify-between gap-2 mb-3">
        <h3 class="mb-0 text-sm font-medium text-n-slate-12">
          {{ t('HOME.PIPELINE.PIX_TITLE') }}
        </h3>
        <router-link
          :to="{ name: 'finance_overview_index', params: { accountId } }"
          class="text-sm font-medium text-n-blue-11 hover:underline"
        >
          {{ t('HOME.PIPELINE.OPEN_FINANCE') }}
        </router-link>
      </div>
      <dl class="grid grid-cols-2 gap-3 mb-0">
        <div>
          <dt class="text-xs text-n-slate-11">
            {{ t('HOME.PIPELINE.PIX_PAYABLE') }}
          </dt>
          <dd class="mb-0 text-base font-semibold tabular-nums text-n-slate-12">
            {{ formatPixCurrency(pixSummary.payable_amount) }}
          </dd>
        </div>
        <div>
          <dt class="text-xs text-n-slate-11">
            {{ t('HOME.PIPELINE.PIX_RECEIVED') }}
          </dt>
          <dd class="mb-0 text-base font-semibold tabular-nums text-n-slate-12">
            {{ formatPixCurrency(pixSummary.received_this_month) }}
          </dd>
        </div>
      </dl>
    </section>
  </HomeCard>
</template>
