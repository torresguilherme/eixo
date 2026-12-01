<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAlert } from 'dashboard/composables';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { STAGE_COLOR_FALLBACK } from 'dashboard/helper/crm/constants';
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

const pipelinesStore = useCrmPipelinesStore();
const dealsStore = useCrmDealsStore();

const selectedPipelineId = ref(null);
const from = ref('');
const to = ref('');

const pipelines = computed(() => pipelinesStore.getPipelines);
const pipelineOptions = computed(() =>
  pipelines.value.map(pipeline => ({
    value: pipeline.id,
    label: pipeline.name,
  }))
);

const isPipelineListLoading = computed(
  () => pipelinesStore.getUIFlags.fetchingList
);
const isMetricsLoading = computed(() => dealsStore.getUIFlags.fetchingMetrics);
const hasPipelines = computed(() => pipelines.value.length > 0);

// Metrics come fully aggregated from the backend. Counts are consolidated, but
// every monetary figure is grouped by currency and must never be summed across
// currencies, so the template renders values per currency bucket.
const metrics = computed(() => dealsStore.getMetrics);
const metricsError = computed(() => dealsStore.getMetricsError);
const summary = computed(() => metrics.value?.summary || {});
const currencyBreakdown = computed(
  () => metrics.value?.currencyBreakdown || []
);
const stageBreakdown = computed(() => metrics.value?.stageBreakdown || []);
const assigneeBreakdown = computed(
  () => metrics.value?.assigneeBreakdown || []
);
const maxStageCount = computed(() =>
  Math.max(...stageBreakdown.value.map(row => row.count), 1)
);

const loadMetrics = async () => {
  try {
    await dealsStore.fetchMetrics({
      pipelineId: selectedPipelineId.value || undefined,
      from: from.value || undefined,
      to: to.value || undefined,
    });
  } catch {
    // The store records the failure for the inline error state, so the user can
    // retry without the previous figures being shown as current.
  }
};

const handlePipelineChange = value => {
  selectedPipelineId.value = Number(value);
};

const initialize = async () => {
  try {
    await pipelinesStore.ensureLoaded();
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
    return;
  }
  selectedPipelineId.value = pipelinesStore.getDefaultPipeline?.id || null;
};

// A pipeline or period change must always request fresh metrics from the
// backend instead of reusing the previous result.
watch([selectedPipelineId, from, to], loadMetrics);

onMounted(initialize);
</script>

<template>
  <CrmPageLayout
    :title="t('CRM.OVERVIEW.TITLE')"
    :subtitle="t('CRM.OVERVIEW.SUBTITLE')"
  >
    <template #actions>
      <Select
        v-if="pipelineOptions.length"
        :model-value="selectedPipelineId"
        :options="pipelineOptions"
        :aria-label="t('CRM.OVERVIEW.PIPELINE')"
        @update:model-value="handlePipelineChange"
      />
    </template>

    <div
      v-if="isPipelineListLoading && !hasPipelines"
      class="flex items-center justify-center h-full"
    >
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

    <!-- The filter controls stay mounted while the metrics load, so changing one
         filter never hides the others and the user can refine the period. -->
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

      <div
        v-if="isMetricsLoading"
        class="flex items-center justify-center py-16"
      >
        <Spinner />
      </div>

      <EmptyStateLayout
        v-else-if="metricsError"
        :title="t('CRM.OVERVIEW.ERROR')"
        :subtitle="metricsError"
        :show-backdrop="false"
      >
        <template #actions>
          <Button
            color="blue"
            :label="t('CRM.OVERVIEW.RETRY')"
            @click="loadMetrics"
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

      <template v-else>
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
            :label="t('CRM.OVERVIEW.KPI.WIN_RATE')"
            :value="`${Number(summary.winRate || 0).toFixed(1)}%`"
          />
        </div>

        <!-- Money is always presented per currency; the buckets are never added
             together, so each value keeps the currency it was stored in. -->
        <section
          v-for="row in currencyBreakdown"
          :key="row.currency"
          class="flex flex-col gap-3"
        >
          <h3 class="text-sm font-medium text-n-slate-12">
            {{ row.currency }}
          </h3>
          <div class="grid grid-cols-2 gap-4 lg:grid-cols-4">
            <MetricCard
              :label="t('CRM.OVERVIEW.KPI.OPEN_VALUE')"
              :value="formatDealValue(row.openValue, row.currency)"
            />
            <MetricCard
              :label="t('CRM.OVERVIEW.KPI.WON_VALUE')"
              :value="formatDealValue(row.wonValue, row.currency)"
              tone="positive"
            />
            <MetricCard
              :label="t('CRM.OVERVIEW.KPI.LOST_VALUE')"
              :value="formatDealValue(row.lostValue, row.currency)"
              tone="negative"
            />
            <MetricCard
              :label="t('CRM.OVERVIEW.KPI.WEIGHTED_VALUE')"
              :value="formatDealValue(row.weightedValue, row.currency)"
            />
            <MetricCard
              :label="t('CRM.OVERVIEW.KPI.AVERAGE_VALUE')"
              :value="formatDealValue(row.averageValue, row.currency)"
            />
          </div>
        </section>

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
                  <span class="flex items-center gap-2 text-n-slate-11">
                    <span
                      v-for="value in row.values"
                      :key="value.currency"
                      class="text-n-slate-11"
                    >
                      {{ formatDealValue(value.value, value.currency) }}
                    </span>
                    <span class="text-n-slate-10">{{ row.count }}</span>
                  </span>
                </div>
                <div class="w-full h-1.5 rounded-full bg-n-alpha-2">
                  <div
                    class="h-full rounded-full"
                    :style="{
                      width: `${(row.count / maxStageCount) * 100}%`,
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
                :key="row.id || 'unassigned'"
                class="flex items-center justify-between text-sm"
              >
                <span class="truncate text-n-slate-12">
                  {{ row.name || t('CRM.COMMON.UNASSIGNED') }}
                </span>
                <span class="flex items-center gap-2 text-n-slate-11">
                  <span v-for="value in row.values" :key="value.currency">
                    {{ formatDealValue(value.value, value.currency) }}
                  </span>
                  <span class="text-n-slate-10">{{ row.count }}</span>
                </span>
              </li>
            </ul>
          </section>
        </div>
      </template>
    </div>
  </CrmPageLayout>
</template>
