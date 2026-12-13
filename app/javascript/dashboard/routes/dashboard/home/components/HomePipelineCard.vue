<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import {
  DEFAULT_DEAL_CURRENCY,
  STAGE_COLOR_FALLBACK,
} from 'dashboard/helper/crm/constants';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';
import HomeCard from './HomeCard.vue';
import HomeEmptyState from './HomeEmptyState.vue';

const props = defineProps({
  summary: { type: Object, default: null },
  pipeline: { type: Object, default: null },
  accountId: { type: [Number, String], required: true },
  isAdmin: { type: Boolean, default: false },
});

const { t } = useI18n();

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
      <dl class="grid grid-cols-2 gap-3 mb-4 sm:grid-cols-4">
        <div class="p-3 rounded-xl bg-n-alpha-1">
          <dt class="text-xs text-n-slate-11">
            {{ t('HOME.PIPELINE.OPEN_DEALS') }}
          </dt>
          <dd class="text-lg font-semibold text-n-slate-12">
            {{ summary?.openCount || 0 }}
          </dd>
        </div>
        <div class="p-3 rounded-xl bg-n-alpha-1">
          <dt class="text-xs text-n-slate-11">
            {{ t('HOME.PIPELINE.OPEN_VALUE') }}
          </dt>
          <dd class="text-lg font-semibold truncate text-n-slate-12">
            {{ money(summary?.openValue) }}
          </dd>
        </div>
        <div class="p-3 rounded-xl bg-n-alpha-1">
          <dt class="text-xs text-n-slate-11">
            {{ t('HOME.PIPELINE.WON_VALUE') }}
          </dt>
          <dd class="text-lg font-semibold truncate text-n-teal-11">
            {{ money(summary?.wonValue) }}
          </dd>
        </div>
        <div class="p-3 rounded-xl bg-n-alpha-1">
          <dt class="text-xs text-n-slate-11">
            {{ t('HOME.PIPELINE.WIN_RATE') }}
          </dt>
          <dd class="text-lg font-semibold text-n-slate-12">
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
  </HomeCard>
</template>
