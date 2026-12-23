<script setup>
import { formatPercent } from 'dashboard/helper/interfaceLocale';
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

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import MetricCard from '../components/MetricCard.vue';
import AttentionDeals from '../components/AttentionDeals.vue';
import PipelineTemplatePicker from '../components/PipelineTemplatePicker.vue';
import {
  PERIOD_PRESETS,
  presetRange,
  matchPreset,
} from 'dashboard/helper/crm/periodPresets';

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
  unweightedCount: 0,
  averageValue: 0,
  stageBreakdown: [],
  assigneeBreakdown: [],
};

const selectedPipelineId = ref(null);
const selectedCurrency = ref('');
const from = ref('');
const to = ref('');
const showCustomPeriod = ref(false);
const activePreset = computed(() =>
  showCustomPeriod.value ? 'custom' : matchPreset(from.value, to.value)
);
const choosePreset = preset => {
  showCustomPeriod.value = preset === 'custom';
  if (preset === 'custom') return;
  const range = presetRange(preset);
  from.value = range.from;
  to.value = range.to;
};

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

const openDeals = computed(() => dealsStore.getDeals);
const closedCount = computed(
  () => (summary.value.wonCount || 0) + (summary.value.lostCount || 0)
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

// The attention list reads the open deals of the pipeline (with their next
// task and time in stage), the same data the board shows.
const loadAttention = async () => {
  if (!selectedPipelineId.value) return;
  try {
    await dealsStore.fetchAll(
      { pipelineId: selectedPipelineId.value, status: 'open' },
      { silent: true }
    );
  } catch {
    // The panel just stays empty; the metrics above still load.
  }
};

const handlePipelineChange = async value => {
  selectedPipelineId.value = Number(value);
  await Promise.all([loadSummary(), loadAttention()]);
};

const openDeal = deal =>
  router.push(accountScopedRoute('crm_deal_detail_index', { dealId: deal.id }));

const handleTemplateCreated = async pipeline => {
  await handlePipelineChange(pipeline.id);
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
  if (selectedPipelineId.value) {
    await Promise.all([loadSummary(), loadAttention()]);
  }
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
  <ModulePageLayout
    :title="t('CRM.OVERVIEW.TITLE')"
    :subtitle="t('CRM.OVERVIEW.SUBTITLE')"
  >
    <template #actions>
      <Select
        v-if="currencyOptions.length > 1"
        size="sm"
        :model-value="currency"
        :options="currencyOptions"
        :aria-label="t('CRM.OVERVIEW.CURRENCY')"
        @update:model-value="handleCurrencyChange"
      />
      <Select
        v-if="pipelineOptions.length"
        size="sm"
        :model-value="selectedPipelineId || activePipeline?.id"
        :options="pipelineOptions"
        :aria-label="t('CRM.OVERVIEW.PIPELINE')"
        @update:model-value="handlePipelineChange"
      />
    </template>

    <div v-if="isLoading" class="flex items-center justify-center h-full">
      <Spinner />
    </div>

    <PipelineTemplatePicker
      v-else-if="!hasPipelines"
      :is-admin="isAdmin"
      @created="handleTemplateCreated"
      @customize="router.push(accountScopedRoute('crm_settings_index'))"
    />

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
        <div
          class="flex flex-wrap gap-1 p-1 rounded-lg bg-n-alpha-1"
          role="group"
          :aria-label="t('CRM.OVERVIEW.PERIOD.LABEL')"
        >
          <button
            v-for="preset in [...PERIOD_PRESETS, 'custom']"
            :key="preset"
            type="button"
            class="px-3 py-1 text-sm rounded-md"
            :class="
              activePreset === preset
                ? 'bg-n-solid-1 text-n-slate-12 shadow-sm font-medium'
                : 'text-n-slate-11 hover:text-n-slate-12'
            "
            @click="choosePreset(preset)"
          >
            {{ t(`CRM.OVERVIEW.PERIOD.${preset.toUpperCase()}`) }}
          </button>
        </div>
        <template v-if="activePreset === 'custom'">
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
        </template>
      </div>

      <div class="grid grid-cols-2 gap-4 lg:grid-cols-4">
        <MetricCard
          size="lg"
          icon="i-lucide-briefcase"
          :label="t('CRM.OVERVIEW.KPI.OPEN_VALUE')"
          :value="formatDealValue(summary.openValue, currency)"
          :helper="
            t(
              'CRM.OVERVIEW.KPI.OPEN_HELPER',
              { count: summary.openCount },
              summary.openCount
            )
          "
        />
        <MetricCard
          size="lg"
          icon="i-lucide-target"
          :label="t('CRM.OVERVIEW.KPI.WEIGHTED_VALUE')"
          :value="formatDealValue(summary.weightedValue, currency)"
          :helper="
            summary.unweightedCount
              ? t('CRM.OVERVIEW.KPI.UNWEIGHTED_HELPER', summary.unweightedCount)
              : t('CRM.OVERVIEW.KPI.WEIGHTED_HELPER')
          "
        />
        <MetricCard
          size="lg"
          icon="i-lucide-trophy"
          tone="positive"
          :label="t('CRM.OVERVIEW.KPI.WON_VALUE')"
          :value="formatDealValue(summary.wonValue, currency)"
          :helper="
            t(
              'CRM.OVERVIEW.KPI.WON_HELPER',
              { count: summary.wonCount },
              summary.wonCount
            )
          "
        />
        <MetricCard
          size="lg"
          icon="i-lucide-percent"
          :label="t('CRM.OVERVIEW.KPI.WIN_RATE')"
          :value="formatPercent(summary.winRate)"
          :helper="
            t('CRM.OVERVIEW.KPI.WIN_RATE_HELPER', {
              won: summary.wonCount,
              closed: closedCount,
            })
          "
        />
      </div>

      <div class="grid grid-cols-1 gap-6 lg:grid-cols-3">
        <div class="grid grid-cols-2 gap-4 lg:col-span-1 lg:grid-cols-1">
          <MetricCard
            icon="i-lucide-circle-x"
            tone="negative"
            :label="t('CRM.OVERVIEW.KPI.LOST_VALUE')"
            :value="formatDealValue(summary.lostValue, currency)"
            :helper="
              t(
                'CRM.OVERVIEW.KPI.LOST_HELPER',
                { count: summary.lostCount },
                summary.lostCount
              )
            "
          />
          <MetricCard
            icon="i-lucide-receipt"
            :label="t('CRM.OVERVIEW.KPI.AVERAGE_VALUE')"
            :value="formatDealValue(summary.averageValue, currency)"
            :helper="
              t(
                'CRM.OVERVIEW.KPI.TOTAL_HELPER',
                { count: summary.totalCount },
                summary.totalCount
              )
            "
          />
        </div>
        <AttentionDeals
          class="lg:col-span-2"
          :deals="openDeals"
          @open="openDeal"
        >
          <template #actions>
            <router-link
              class="text-sm text-n-blue-11 hover:underline"
              :to="
                accountScopedRoute(
                  'crm_pipeline_index',
                  {},
                  { pipelineId: selectedPipelineId, review: 'attention' }
                )
              "
            >
              {{ t('CRM.PIPELINE.REVIEW.OPEN_REVIEW') }}
            </router-link>
          </template>
        </AttentionDeals>
      </div>

      <div class="grid grid-cols-1 gap-6 lg:grid-cols-2">
        <section class="p-6 border rounded-lg border-n-weak bg-n-solid-1">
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

        <section class="p-6 border rounded-lg border-n-weak bg-n-solid-1">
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
  </ModulePageLayout>
</template>
