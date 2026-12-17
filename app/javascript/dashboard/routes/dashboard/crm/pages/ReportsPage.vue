<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAccount } from 'dashboard/composables/useAccount';
import { usePolicy } from 'dashboard/composables/usePolicy';
import camelcaseKeys from 'camelcase-keys';
import CrmReportsAPI from 'dashboard/api/crm/reports';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';
import { messageStamp } from 'shared/helpers/timeHelper';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';

const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const { checkPermissions } = usePolicy();
const pipelinesStore = useCrmPipelinesStore();

const pad = value => String(value).padStart(2, '0');
const today = new Date();
const month = ref(`${today.getFullYear()}-${pad(today.getMonth() + 1)}`);
const pipelineId = ref('');
const report = ref(null);
const isLoading = ref(false);

const pipelineOptions = computed(() =>
  pipelinesStore.getPipelines.map(pipeline => ({
    value: pipeline.id,
    label: pipeline.name,
  }))
);

const monthRange = value => {
  const [year, monthIndex] = value.split('-').map(Number);
  const lastDay = new Date(year, monthIndex, 0).getDate();
  return { since: `${value}-01`, until: `${value}-${pad(lastDay)}` };
};

const monthLabel = computed(() => {
  if (!report.value?.goals?.month) return '';
  const [year, monthIndex] = report.value.goals.month.split('-').map(Number);
  return messageStamp(
    new Date(year, monthIndex - 1, 1).getTime() / 1000,
    'LLLL yyyy'
  );
});

const load = async () => {
  if (!month.value) return;
  isLoading.value = true;
  try {
    const { data } = await CrmReportsAPI.get({
      ...monthRange(month.value),
      ...(pipelineId.value ? { pipeline_id: pipelineId.value } : {}),
    });
    report.value = data.payload
      ? camelcaseKeys(data.payload, { deep: true })
      : null;
    if (report.value && !pipelineId.value) {
      pipelineId.value = report.value.pipeline.id;
    }
  } catch (error) {
    useAlert(error.message || t('CRM.REPORTS.LOAD_ERROR'));
  } finally {
    isLoading.value = false;
  }
};

const funnel = computed(() => report.value?.funnel || []);
const reviewRoute = stageId =>
  accountScopedRoute(
    'crm_pipeline_index',
    {},
    {
      pipelineId: report.value.pipeline.id,
      review: 'open',
      stageId,
    }
  );
const funnelMax = computed(() =>
  Math.max(1, ...funnel.value.map(row => row.entered))
);
const agents = computed(() => report.value?.agents || []);
const goalRows = computed(() => {
  const goals = report.value?.goals;
  if (!goals) return [];
  const rows = goals.team
    ? [{ ...goals.team, name: t('CRM.REPORTS.GOALS.TEAM') }]
    : [];
  return [...rows, ...goals.agents];
});

const percent = (achieved, target) => {
  const goal = Number(target);
  if (!goal) return 0;
  return Math.min(100, Math.round((Number(achieved) / goal) * 100));
};

const formatPercent = value => (value === null ? '—' : `${value}%`);

const barWidth = entered => `${(entered / funnelMax.value) * 100}%`;

const formatDuration = hours => {
  if (hours === null) return '—';
  return hours >= 48
    ? t('CRM.REPORTS.FUNNEL.DAYS', { n: Math.round(hours / 24) })
    : t('CRM.REPORTS.FUNNEL.HOURS', { n: hours });
};

const canSetGoals = computed(() => checkPermissions(['administrator']));

watch([month, pipelineId], (current, previous) => {
  if (current[0] !== previous[0] || current[1] !== previous[1]) load();
});

onMounted(async () => {
  try {
    await pipelinesStore.ensureLoaded();
  } catch (error) {
    useAlert(error.message || t('CRM.REPORTS.LOAD_ERROR'));
  }
  load();
});
</script>

<template>
  <ModulePageLayout
    :title="t('CRM.REPORTS.TITLE')"
    :subtitle="t('CRM.REPORTS.SUBTITLE')"
  >
    <template #actions>
      <Input
        v-model="month"
        type="month"
        :aria-label="t('CRM.REPORTS.MONTH')"
      />
      <Select
        v-if="pipelineOptions.length"
        v-model="pipelineId"
        size="sm"
        :options="pipelineOptions"
        :aria-label="t('CRM.REPORTS.PIPELINE')"
      />
    </template>

    <div
      v-if="isLoading && !report"
      class="flex items-center justify-center h-full"
    >
      <Spinner />
    </div>

    <p
      v-else-if="!report"
      class="px-6 py-16 mb-0 text-sm text-center text-n-slate-11"
    >
      {{ t('CRM.REPORTS.NO_PIPELINE') }}
    </p>

    <div v-else class="flex flex-col w-full max-w-6xl gap-6 px-6 py-4 mx-auto">
      <section class="flex flex-col gap-3" data-test="crm-report-goals">
        <div class="flex items-center justify-between gap-2">
          <h2 class="mb-0 text-base font-medium text-n-slate-12">
            {{ t('CRM.REPORTS.GOALS.TITLE', { month: monthLabel }) }}
          </h2>
          <router-link
            v-if="canSetGoals"
            :to="accountScopedRoute('crm_settings_index')"
          >
            <Button
              size="sm"
              variant="link"
              :label="t('CRM.REPORTS.GOALS.SET_GOALS')"
            />
          </router-link>
        </div>
        <p v-if="!goalRows.length" class="mb-0 text-sm text-n-slate-11">
          {{ t('CRM.REPORTS.GOALS.EMPTY') }}
        </p>
        <div
          v-else
          class="grid grid-cols-1 gap-3 md:grid-cols-2 xl:grid-cols-3"
        >
          <article
            v-for="goal in goalRows"
            :key="goal.id"
            class="flex flex-col gap-2 p-4 border rounded-lg border-n-weak bg-n-solid-1"
          >
            <span class="text-sm font-medium text-n-slate-12">
              {{ goal.name }}
            </span>
            <template v-if="Number(goal.targetValue)">
              <div class="flex justify-between text-xs text-n-slate-11">
                <span>
                  {{
                    t('CRM.REPORTS.GOALS.VALUE', {
                      achieved: formatDealValue(goal.wonValue),
                      target: formatDealValue(goal.targetValue),
                    })
                  }}
                </span>
                <span>{{
                  formatPercent(percent(goal.wonValue, goal.targetValue))
                }}</span>
              </div>
              <div class="h-2 overflow-hidden rounded-full bg-n-alpha-2">
                <div
                  class="h-full rounded-full bg-n-teal-9"
                  :style="{
                    width: `${percent(goal.wonValue, goal.targetValue)}%`,
                  }"
                />
              </div>
            </template>
            <template v-if="goal.targetWonCount">
              <div class="flex justify-between text-xs text-n-slate-11">
                <span>
                  {{
                    t('CRM.REPORTS.GOALS.DEALS', {
                      achieved: goal.wonCount,
                      target: goal.targetWonCount,
                    })
                  }}
                </span>
                <span>{{
                  formatPercent(percent(goal.wonCount, goal.targetWonCount))
                }}</span>
              </div>
              <div class="h-2 overflow-hidden rounded-full bg-n-alpha-2">
                <div
                  class="h-full rounded-full bg-n-blue-9"
                  :style="{
                    width: `${percent(goal.wonCount, goal.targetWonCount)}%`,
                  }"
                />
              </div>
            </template>
          </article>
        </div>
      </section>

      <section class="flex flex-col gap-3" data-test="crm-report-funnel">
        <div class="flex flex-wrap items-start justify-between gap-2">
          <div>
            <h2 class="mb-0 text-base font-medium text-n-slate-12">
              {{ t('CRM.REPORTS.FUNNEL.TITLE') }}
            </h2>
            <p class="mb-0 text-sm text-n-slate-11">
              {{ t('CRM.REPORTS.FUNNEL.SUBTITLE') }}
            </p>
          </div>
          <router-link
            :to="reviewRoute()"
            class="text-sm text-n-blue-11 hover:underline"
          >
            {{ t('CRM.REPORTS.FUNNEL.REVIEW_OPEN') }}
          </router-link>
        </div>
        <p
          v-if="!funnel.some(row => row.entered)"
          class="mb-0 text-sm text-n-slate-11"
        >
          {{ t('CRM.REPORTS.FUNNEL.EMPTY') }}
        </p>
        <table v-else class="w-full text-sm">
          <thead>
            <tr class="text-left text-n-slate-11">
              <th class="py-2 font-medium">
                {{ t('CRM.REPORTS.FUNNEL.STAGE') }}
              </th>
              <th class="py-2 font-medium">
                {{ t('CRM.REPORTS.FUNNEL.ENTERED') }}
              </th>
              <th class="py-2 font-medium text-right">
                {{ t('CRM.REPORTS.FUNNEL.CONVERSION') }}
              </th>
              <th class="py-2 font-medium text-right">
                {{ t('CRM.REPORTS.FUNNEL.AVERAGE_TIME') }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr
              v-for="row in funnel"
              :key="row.stageId"
              class="border-t border-n-weak"
            >
              <td class="py-2">
                <router-link
                  :to="reviewRoute(row.stageId)"
                  :aria-label="
                    t('CRM.REPORTS.FUNNEL.REVIEW_STAGE', { stage: row.name })
                  "
                  class="text-n-blue-11 hover:underline"
                >
                  {{ row.name }}
                </router-link>
              </td>
              <td class="py-2">
                <div class="flex items-center gap-2">
                  <div
                    class="h-3 rounded bg-n-blue-9 max-w-64"
                    :class="{ 'min-w-2': row.entered }"
                    :style="{ width: barWidth(row.entered) }"
                  />
                  <span class="text-n-slate-12">{{ row.entered }}</span>
                </div>
              </td>
              <td class="py-2 text-right text-n-slate-12">
                {{ formatPercent(row.conversionRate) }}
              </td>
              <td class="py-2 text-right text-n-slate-12">
                {{ formatDuration(row.averageHours) }}
              </td>
            </tr>
          </tbody>
        </table>
      </section>

      <section class="flex flex-col gap-3" data-test="crm-report-agents">
        <h2 class="mb-0 text-base font-medium text-n-slate-12">
          {{ t('CRM.REPORTS.AGENTS.TITLE') }}
        </h2>
        <p v-if="!agents.length" class="mb-0 text-sm text-n-slate-11">
          {{ t('CRM.REPORTS.AGENTS.EMPTY') }}
        </p>
        <div v-else class="overflow-x-auto">
          <table class="w-full text-sm">
            <thead>
              <tr class="text-left text-n-slate-11">
                <th class="py-2 font-medium">
                  {{ t('CRM.REPORTS.AGENTS.NAME') }}
                </th>
                <th class="py-2 font-medium text-right">
                  {{ t('CRM.REPORTS.AGENTS.CREATED') }}
                </th>
                <th class="py-2 font-medium text-right">
                  {{ t('CRM.REPORTS.AGENTS.WON') }}
                </th>
                <th class="py-2 font-medium text-right">
                  {{ t('CRM.REPORTS.AGENTS.LOST') }}
                </th>
                <th class="py-2 font-medium text-right">
                  {{ t('CRM.REPORTS.AGENTS.WIN_RATE') }}
                </th>
                <th class="py-2 font-medium text-right">
                  {{ t('CRM.REPORTS.AGENTS.WON_VALUE') }}
                </th>
                <th class="py-2 font-medium text-right">
                  {{ t('CRM.REPORTS.AGENTS.OPEN_VALUE') }}
                </th>
              </tr>
            </thead>
            <tbody>
              <tr
                v-for="agent in agents"
                :key="agent.userId || 'unassigned'"
                class="border-t border-n-weak"
              >
                <td class="py-2 text-n-slate-12">
                  {{ agent.name || t('CRM.REPORTS.AGENTS.UNASSIGNED') }}
                </td>
                <td class="py-2 text-right">{{ agent.created }}</td>
                <td class="py-2 text-right">{{ agent.won }}</td>
                <td class="py-2 text-right">{{ agent.lost }}</td>
                <td class="py-2 text-right">
                  {{ formatPercent(agent.winRate) }}
                </td>
                <td class="py-2 text-right">
                  {{ formatDealValue(agent.wonValue) }}
                </td>
                <td class="py-2 text-right">
                  {{ formatDealValue(agent.openValue) }}
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>
    </div>
  </ModulePageLayout>
</template>
