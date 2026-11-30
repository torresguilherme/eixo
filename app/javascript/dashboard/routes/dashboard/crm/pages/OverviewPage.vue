<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAlert } from 'dashboard/composables';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { DEFAULT_DEAL_CURRENCY } from 'dashboard/helper/crm/constants';
import {
  computeAssigneeBreakdown,
  computeStageBreakdown,
  filterDealsByPeriod,
  summarizeDeals,
} from 'dashboard/helper/crm/dealMetrics';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';

import Button from 'dashboard/components-next/button/Button.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

import CrmPageLayout from '../components/CrmPageLayout.vue';
import MetricCard from '../components/MetricCard.vue';

const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute } = useAccount();

const pipelinesStore = useCrmPipelinesStore();
const dealsStore = useCrmDealsStore();

const selectedPipelineId = ref(null);
const from = ref('');
const to = ref('');
const allDeals = ref([]);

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

const isLoading = computed(
  () =>
    pipelinesStore.getUIFlags.fetchingList ||
    dealsStore.getUIFlags.fetchingMetrics
);
const hasPipelines = computed(() => pipelines.value.length > 0);

const scopedDeals = computed(() =>
  filterDealsByPeriod(allDeals.value, { from: from.value, to: to.value })
);
const summary = computed(() => summarizeDeals(scopedDeals.value));
const stageBreakdown = computed(() =>
  computeStageBreakdown(scopedDeals.value, stages.value)
);
const assigneeBreakdown = computed(() =>
  computeAssigneeBreakdown(scopedDeals.value)
);
const maxStageValue = computed(() =>
  Math.max(...stageBreakdown.value.map(row => row.value), 1)
);
const isTruncated = computed(() => dealsStore.getMetricsTruncated);
const metricsTotalCount = computed(() => dealsStore.getMetricsTotalCount);

const currency = computed(
  () =>
    allDeals.value.find(deal => deal.currency)?.currency ||
    DEFAULT_DEAL_CURRENCY
);

const loadMetrics = async () => {
  try {
    allDeals.value = await dealsStore.fetchAllDeals({
      pipelineId: selectedPipelineId.value || undefined,
    });
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
  }
};

const handlePipelineChange = async value => {
  selectedPipelineId.value = Number(value);
  await loadMetrics();
};

const initialize = async () => {
  try {
    await pipelinesStore.ensureLoaded();
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
    return;
  }
  selectedPipelineId.value = pipelinesStore.getDefaultPipeline?.id || null;
  if (selectedPipelineId.value) await loadMetrics();
};

onMounted(initialize);
</script>

<template>
  <CrmPageLayout :title="t('CRM.OVERVIEW.TITLE')" :subtitle="t('CRM.OVERVIEW.SUBTITLE')">
    <template #actions>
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
          color="blue"
          :label="t('CRM.PIPELINE.GO_TO_SETTINGS')"
          @click="router.push(accountScopedRoute('crm_settings_index'))"
        />
      </template>
    </EmptyStateLayout>

    <EmptyStateLayout
      v-else-if="!summary.total"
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
      <div
        v-if="isTruncated"
        class="flex items-start gap-2 px-4 py-3 text-sm border rounded-lg bg-n-amber-3 border-n-amber-4 text-n-amber-11"
      >
        <Icon icon="i-lucide-triangle-alert" class="mt-0.5 shrink-0" />
        <span>
          {{
            t('CRM.OVERVIEW.TRUNCATED', {
              loaded: allDeals.length,
              total: metricsTotalCount,
            })
          }}
        </span>
      </div>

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
          :value="String(summary.total)"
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
          :value="`${summary.winRate.toFixed(1)}%`"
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
                    :style="{ background: row.stage.color || '#1f93ff' }"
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
                    background: row.stage.color || '#1f93ff',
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
              :key="row.id || 'unassigned'"
              class="flex items-center justify-between text-sm"
            >
              <span class="truncate text-n-slate-12">
                {{ row.name || t('CRM.COMMON.UNASSIGNED') }}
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
