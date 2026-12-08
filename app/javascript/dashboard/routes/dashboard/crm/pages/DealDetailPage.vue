<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAlert } from 'dashboard/composables';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { useCrmDealLossReasonsStore } from 'dashboard/stores/crm/dealLossReasons';
import { CRM_STAGE_TYPES } from 'dashboard/helper/crm/constants';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';

import Button from 'dashboard/components-next/button/Button.vue';
import DetailsPageLayout from 'dashboard/components-next/DetailsPageLayout.vue';

import DealStatusBadge from '../components/DealStatusBadge.vue';
import AiScoreBadge from '../components/AiScoreBadge.vue';
import DealFormDialog from '../components/DealFormDialog.vue';
import DetailsTab from '../components/deal-detail/DetailsTab.vue';
import ConversationsTab from '../components/deal-detail/ConversationsTab.vue';
import TasksTab from '../components/deal-detail/TasksTab.vue';
import HistoryTab from '../components/deal-detail/HistoryTab.vue';
import ActionsTab from '../components/deal-detail/ActionsTab.vue';

const route = useRoute();
const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute } = useAccount();

const dealsStore = useCrmDealsStore();
const pipelinesStore = useCrmPipelinesStore();
const lossReasonsStore = useCrmDealLossReasonsStore();

const formRef = ref(null);
const activeTab = ref('details');

const dealId = computed(() => Number(route.params.dealId));
const deal = computed(() => dealsStore.getDealById(dealId.value));
const isLoading = computed(
  () => dealsStore.getUIFlags.fetchingItem && !deal.value
);
const isSubmitting = computed(() => dealsStore.getUIFlags.updatingItem);

const tabs = computed(() => [
  { label: t('CRM.DEAL_DETAIL.TABS.DETAILS'), value: 'details' },
  { label: t('CRM.DEAL_DETAIL.TABS.CONVERSATIONS'), value: 'conversations' },
  { label: t('CRM.DEAL_DETAIL.TABS.TASKS'), value: 'tasks' },
  { label: t('CRM.DEAL_DETAIL.TABS.HISTORY'), value: 'history' },
  { label: t('CRM.DEAL_DETAIL.TABS.ACTIONS'), value: 'actions' },
]);

// Only open stages are valid targets when reopening a closed deal.
const openStages = computed(() => {
  const pipeline = pipelinesStore.getPipeline(deal.value?.pipelineId);
  return (pipeline?.pipelineStages || []).filter(
    stage => stage.stageType === CRM_STAGE_TYPES.OPEN
  );
});

const lossReasons = computed(() => lossReasonsStore.getLossReasons);

const goBack = () => router.push(accountScopedRoute('crm_deals_index'));

const loadDeal = async () => {
  try {
    await dealsStore.show(dealId.value);
  } catch (error) {
    useAlert(error.message || t('CRM.DEAL_DETAIL.LOAD_ERROR'));
  }
};

const handleEdit = () => formRef.value?.open({ deal: deal.value });

const handleSubmit = async payload => {
  try {
    await dealsStore.update({ id: deal.value.id, ...payload });
    useAlert(t('CRM.DEAL_DETAIL.UPDATE_SUCCESS'));
    formRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('CRM.FORM.SAVE_ERROR'));
  }
};

onMounted(async () => {
  try {
    await Promise.all([
      pipelinesStore.ensureLoaded(),
      lossReasonsStore.ensureLoaded(),
    ]);
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
  }
  await loadDeal();
});

watch(dealId, async () => {
  await loadDeal();
});
</script>

<template>
  <DetailsPageLayout
    v-if="deal || isLoading"
    v-model:active-tab="activeTab"
    :back-label="t('CRM.DEAL_DETAIL.BACK')"
    :is-loading="isLoading"
    :tabs="tabs"
    @back="goBack"
  >
    <template #header>
      <div v-if="deal" class="flex flex-wrap items-start justify-between gap-3">
        <div class="flex flex-col min-w-0 gap-1">
          <h1 class="mb-0 text-xl font-medium truncate text-n-slate-12">
            {{ deal.name }}
          </h1>
          <span class="text-sm text-n-slate-11">
            {{ formatDealValue(deal.value, deal.currency) }}
            <template v-if="deal.pipelineStage">
              · {{ deal.pipelineStage.name }}
            </template>
          </span>
          <span
            v-if="deal.aiScoreSummary"
            class="flex items-center gap-1.5 text-xs text-n-slate-10"
          >
            <i class="i-lucide-sparkles size-3" />
            {{ deal.aiScoreSummary }}
          </span>
        </div>
        <div class="flex items-center gap-2">
          <AiScoreBadge
            :score="deal.aiScore"
            :band="deal.aiScoreBand"
            :summary="deal.aiScoreSummary"
          />
          <DealStatusBadge :status="deal.status" />
        </div>
      </div>
    </template>

    <template #actions>
      <Button
        v-if="deal"
        color="blue"
        size="sm"
        icon="i-lucide-pencil"
        :label="t('CRM.DEAL_DETAIL.EDIT')"
        @click="handleEdit"
      />
    </template>

    <template v-if="deal">
      <DetailsTab v-show="activeTab === 'details'" :deal="deal" />
      <ConversationsTab
        v-if="activeTab === 'conversations'"
        :deal-id="deal.id"
      />
      <TasksTab v-if="activeTab === 'tasks'" :deal-id="deal.id" />
      <HistoryTab v-if="activeTab === 'history'" :deal="deal" />
      <ActionsTab
        v-if="activeTab === 'actions'"
        :deal="deal"
        :stages="openStages"
        :loss-reasons="lossReasons"
        @edit="handleEdit"
        @deleted="goBack"
      />
    </template>

    <DealFormDialog
      ref="formRef"
      :pipelines="pipelinesStore.getPipelines"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
  </DetailsPageLayout>

  <section
    v-else
    class="flex flex-col items-center justify-center w-full h-full gap-4 bg-n-surface-1"
  >
    <p class="mb-0 text-n-slate-11">{{ t('CRM.DEAL_DETAIL.LOAD_ERROR') }}</p>
    <Button
      variant="faded"
      color="slate"
      :label="t('CRM.COMMON.BACK')"
      @click="goBack"
    />
  </section>
</template>
