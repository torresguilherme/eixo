<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useAlert } from 'dashboard/composables';
import { useCrmRefreshOnFocus } from 'dashboard/composables/crm/useCrmRefreshOnFocus';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import {
  DEFAULT_DEAL_CURRENCY,
  STAGE_COLOR_FALLBACK,
} from 'dashboard/helper/crm/constants';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';

import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

import CrmPageLayout from '../components/CrmPageLayout.vue';
import MetricCard from '../components/MetricCard.vue';

const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const { isAdmin } = useAdmin();

const pipelinesStore = useCrmPipelinesStore();
const dealsStore = useCrmDealsStore();

const EMPTY_SUMMARY = {
  currency: '',
  availableCurrencies: [],
  totalCount: 0,
  openCount: 0,
  wonCount: 0,
  lostCount: 0,
  winRate: 0,
  openValue: 0,
  wonValue: 0,
  lostValue: 0,
  weightedValue: 0,
  averageValue: 0,
  stageBreakdown: [],
  assigneeBreakdown: [],
};

const selectedPipelineId = ref(null);
const selectedCurrency = ref('');
const from = ref('');
const to = ref('');

const pipelines = computed(() => pipelinesStore.getPipelines);
const activePipeline = computed(
  () =>
    pipelinesStore.getPipeline(selectedPipelineId.value) ||
    pipelinesStore.getDefaultPipeline
);
const stages = computed(() => activePipeline.value?.pipelineStages || []);
const pipelineOptions = computed(() =>
  pipelines.value.map(pipeline => ({
    value: pipeline.id,
    label: pipeline.name,
  }))
);
const currencyOptions = computed(() =>
  (dealsStore.getSummary?.availableCurrencies || [])
    .filter(Boolean)
    .map(currency => ({ value: currency, label: currency }))
);

const isLoading = computed(
  () =>
    pipelinesStore.getUIFlags.fetchingList ||
    dealsStore.getUIFlags.fetchingSummary
);
const hasPipelines = computed(() => pipelines.value.length > 0);

const summary = computed(() => dealsStore.getSummary || EMPTY_SUMMARY);
const currency = computed(
  () =>
    summary.value.currency || selectedCurrency.value || DEFAULT_DEAL_CURRENCY
);

// The API returns stages by id; reuse the pipeline's stage order so the bar
// chart and its labels stay stable.
const stageBreakdown = computed(() => {
  const rows = summary.value.stageBreakdown || [];
  const byStage = new Map(rows.map(row => [row.pipelineStageId, row]));
  return stages.value.map(stage => ({
    stage,
    count: byStage.get(stage.id)?.count || 0,
    value: byStage.get(stage.id)?.value || 0,
  }));
});
const assigneeBreakdown = computed(() => summary.value.assigneeBreakdown || []);
const maxStageValue = computed(() =>
  Math.max(...stageBreakdown.value.map(row => row.value), 1)
);

const loadSummary = async ({ silent = false } = {}) => {
  try {
    await dealsStore.fetchSummary(
      {
        pipelineId: selectedPipelineId.value || undefined,
        currency: selectedCurrency.value || undefined,
        from: from.value || undefined,
        to: to.value || undefined,
      },
      { silent }
    );
    const loaded = dealsStore.getSummary;
    if (loaded && !selectedCurrency.value && loaded.currency) {
      selectedCurrency.value = loaded.currency;
    }
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
  }
};

const handlePipelineChange = async value => {
  selectedPipelineId.value = Number(value);
  await loadSummary();
};

const handleCurrencyChange = async value => {
  selectedCurrency.value = value;
  await loadSummary();
};

const initialize = async () => {
  try {
    await pipelinesStore.ensureLoaded();
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
    return;
  }
  selectedPipelineId.value = pipelinesStore.getDefaultPipeline?.id || null;
  if (selectedPipelineId.value) await loadSummary();
};

watch([from, to], () => {
  if (selectedPipelineId.value) loadSummary();
});

// Coming back to the tab refreshes the metrics so the KPIs stay current.
useCrmRefreshOnFocus(() => {
  if (selectedPipelineId.value) loadSummary({ silent: true });
});

onMounted(initialize);
</script>

<template>
  <CrmPageLayout
    :title="t('CRM.OVERVIEW.TITLE')"
    :subtitle="t('CRM.OVERVIEW.SUBTITLE')"
  >
    <template #actions>
      <Select
        v-if="currencyOptions.length > 1"
        :model-value="currency"
        :options="currencyOptions"
        :aria-label="t('CRM.OVERVIEW.CURRENCY')"
        @update:model-value="handleCurrencyChange"
      />
      <Select
        v-if="pipelineOptions.length"
        :model-value="selectedPipelineId"
        :options="pipelineOptions"
        :aria-label="t('CRM.OVERVIEW.PIPELINE')"
        @update:model-value="handlePipelineChange"
      />
    </template>

    <div v-if="isLoading" class="flex items-center justify-center h-full">
      <Spinner />
    </div>

    <EmptyStateLayout
      v-else-if="!hasPipelines"
      :title="t('CRM.PIPELINE.NO_PIPELINES')"
      :subtitle="t('CRM.PIPELINE.NO_PIPELINES_SUBTITLE')"
      :show-backdrop="false"
    >
      <template #actions>
        <Button
          v-if="isAdmin"
          color="blue"
          :label="t('CRM.PIPELINE.GO_TO_SETTINGS')"
          @click="router.push(accountScopedRoute('crm_settings_index'))"
        />
      </template>
    </EmptyStateLayout>

    <EmptyStateLayout
      v-else-if="!summary.totalCount"
      :title="t('CRM.OVERVIEW.NO_DATA')"
      :subtitle="t('CRM.OVERVIEW.NO_DATA_SUBTITLE')"
      :show-backdrop="false"
    >
      <template #actions>
        <Button
          color="blue"
          :label="t('CRM.PIPELINE.ADD_DEAL')"
          @click="router.push(accountScopedRoute('crm_pipeline_index'))"
        />
      </template>
    </EmptyStateLayout>

    <div v-else class="flex flex-col gap-6 p-6">
      <div class="flex flex-wrap items-end gap-3">
        <Input
          v-model="from"
          type="date"
          size="sm"
          :label="t('CRM.OVERVIEW.PERIOD_FROM')"
        />
        <Input
          v-model="to"
          type="date"
          size="sm"
          :label="t('CRM.OVERVIEW.PERIOD_TO')"
        />
      </div>

      <div class="grid grid-cols-2 gap-4 lg:grid-cols-4">
        <MetricCard
          :label="t('CRM.OVERVIEW.KPI.TOTAL_DEALS')"
          :value="String(summary.totalCount)"
        />
        <MetricCard
          :label="t('CRM.OVERVIEW.KPI.OPEN_COUNT')"
          :value="String(summary.openCount)"
        />
        <MetricCard
          :label="t('CRM.OVERVIEW.KPI.WON_COUNT')"
          :value="String(summary.wonCount)"
          tone="positive"
        />
        <MetricCard
          :label="t('CRM.OVERVIEW.KPI.LOST_COUNT')"
          :value="String(summary.lostCount)"
          tone="negative"
        />
        <MetricCard
          :label="t('CRM.OVERVIEW.KPI.OPEN_VALUE')"
          :value="formatDealValue(summary.openValue, currency)"
        />
        <MetricCard
          :label="t('CRM.OVERVIEW.KPI.WON_VALUE')"
          :value="formatDealValue(summary.wonValue, currency)"
          tone="positive"
        />
        <MetricCard
          :label="t('CRM.OVERVIEW.KPI.LOST_VALUE')"
          :value="formatDealValue(summary.lostValue, currency)"
          tone="negative"
        />
        <MetricCard
          :label="t('CRM.OVERVIEW.KPI.WEIGHTED_VALUE')"
          :value="formatDealValue(summary.weightedValue, currency)"
        />
        <MetricCard
          :label="t('CRM.OVERVIEW.KPI.AVERAGE_VALUE')"
          :value="formatDealValue(summary.averageValue, currency)"
        />
        <MetricCard
          :label="t('CRM.OVERVIEW.KPI.WIN_RATE')"
          :value="`${Number(summary.winRate).toFixed(1)}%`"
        />
      </div>

      <div class="grid grid-cols-1 gap-6 lg:grid-cols-2">
        <section class="p-6 border rounded-xl border-n-weak bg-n-solid-1">
          <h3 class="mb-4 text-base font-medium text-n-slate-12">
            {{ t('CRM.OVERVIEW.STAGE_BREAKDOWN') }}
          </h3>
          <ul class="flex flex-col gap-3 m-0 list-none">
            <li
              v-for="row in stageBreakdown"
              :key="row.stage.id"
              class="flex flex-col gap-1"
            >
              <div class="flex items-center justify-between text-sm">
                <span class="flex items-center gap-2 text-n-slate-12">
                  <span
                    class="rounded-full size-2 shrink-0"
                    :style="{
                      background: row.stage.color || STAGE_COLOR_FALLBACK,
                    }"
                  />
                  {{ row.stage.name }}
                </span>
                <span class="text-n-slate-11">
                  {{ formatDealValue(row.value, currency) }}
                  <span class="ms-2 text-n-slate-10">{{ row.count }}</span>
                </span>
              </div>
              <div class="w-full h-1.5 rounded-full bg-n-alpha-2">
                <div
                  class="h-full rounded-full"
                  :style="{
                    width: `${(row.value / maxStageValue) * 100}%`,
                    background: row.stage.color || STAGE_COLOR_FALLBACK,
                  }"
                />
              </div>
            </li>
          </ul>
        </section>

        <section class="p-6 border rounded-xl border-n-weak bg-n-solid-1">
          <h3 class="mb-4 text-base font-medium text-n-slate-12">
            {{ t('CRM.OVERVIEW.ASSIGNEE_BREAKDOWN') }}
          </h3>
          <ul class="flex flex-col gap-3 m-0 list-none">
            <li
              v-for="row in assigneeBreakdown"
              :key="row.assigneeId || 'unassigned'"
              class="flex items-center justify-between text-sm"
            >
              <span class="truncate text-n-slate-12">
                {{ row.assigneeName || t('CRM.COMMON.UNASSIGNED') }}
              </span>
              <span class="text-n-slate-11">
                {{ formatDealValue(row.value, currency) }}
                <span class="ms-2 text-n-slate-10">{{ row.count }}</span>
              </span>
            </li>
          </ul>
        </section>
      </div>
    </div>
  </CrmPageLayout>
</template>
