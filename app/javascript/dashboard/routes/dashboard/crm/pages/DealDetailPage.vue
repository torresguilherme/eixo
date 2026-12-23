<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useFinanceAccess } from 'dashboard/composables/useFinanceAccess';
import { useMapGetter } from 'dashboard/composables/store';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { useAlert } from 'dashboard/composables';
import { useCrmRefreshOnFocus } from 'dashboard/composables/crm/useCrmRefreshOnFocus';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { useCrmDealLossReasonsStore } from 'dashboard/stores/crm/dealLossReasons';
import { CRM_STAGE_TYPES } from 'dashboard/helper/crm/constants';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';

import Button from 'dashboard/components-next/button/Button.vue';
import DetailsPageLayout from 'dashboard/components-next/DetailsPageLayout.vue';

import DealStatusBadge from '../components/DealStatusBadge.vue';
import DealFormDialog from '../components/DealFormDialog.vue';
import DetailsTab from '../components/deal-detail/DetailsTab.vue';
import ConversationsTab from '../components/deal-detail/ConversationsTab.vue';
import TimelineTab from '../components/deal-detail/TimelineTab.vue';
import DealHeaderActions from '../components/deal-detail/DealHeaderActions.vue';
import TasksTab from '../components/deal-detail/TasksTab.vue';
import CommercialTab from '../components/deal-detail/CommercialTab.vue';

const route = useRoute();
const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute, accountId } = useAccount();
const isFeatureEnabled = useMapGetter('accounts/isFeatureEnabledonAccount');

const dealsStore = useCrmDealsStore();
const pipelinesStore = useCrmPipelinesStore();
const lossReasonsStore = useCrmDealLossReasonsStore();

const formRef = ref(null);
const activeTab = ref('details');
const showProposals = computed(() =>
  isFeatureEnabled.value(accountId.value, FEATURE_FLAGS.PROPOSALS)
);
const showPix = computed(() =>
  isFeatureEnabled.value(accountId.value, FEATURE_FLAGS.PIX)
);
const { canViewFinance } = useFinanceAccess();
const showFinance = computed(
  () =>
    canViewFinance.value &&
    isFeatureEnabled.value(accountId.value, FEATURE_FLAGS.FINANCE)
);

const dealId = computed(() => Number(route.params.dealId));
const deal = computed(() => dealsStore.getDealById(dealId.value));
const isLoading = computed(
  () => dealsStore.getUIFlags.fetchingItem && !deal.value
);
const isSubmitting = computed(() => dealsStore.getUIFlags.updatingItem);

const tabs = computed(() => [
  { label: t('CRM.DEAL_DETAIL.TABS.DETAILS'), value: 'details' },
  { label: t('CRM.DEAL_DETAIL.TABS.TASKS'), value: 'tasks' },
  ...(showProposals.value || showPix.value
    ? [{ label: t('CRM.DEAL_DETAIL.TABS.COMMERCIAL'), value: 'commercial' }]
    : []),
  { label: t('CRM.DEAL_DETAIL.TABS.CONVERSATIONS'), value: 'conversations' },
  { label: t('CRM.DEAL_DETAIL.TABS.TIMELINE'), value: 'history' },
]);

// Only open stages are valid targets when reopening a closed deal.
const openStages = computed(() => {
  const pipeline = pipelinesStore.getPipeline(deal.value?.pipelineId);
  return (pipeline?.pipelineStages || []).filter(
    stage => stage.stageType === CRM_STAGE_TYPES.OPEN
  );
});

const lossReasons = computed(() => lossReasonsStore.getLossReasons);

// Back returns to where the person came from (a conversation, the board, a
// proposal); only a deal opened directly falls back to the deals list.
const goBack = () => {
  const { review, pipelineId, stageId } = route.query;
  if (!review && window.history.state?.back) {
    router.back();
    return;
  }
  const destination = review
    ? accountScopedRoute(
        'crm_pipeline_index',
        {},
        { review, pipelineId, stageId }
      )
    : accountScopedRoute('crm_deals_index');
  router.push(destination);
};

const handleDelete = async () => {
  try {
    await dealsStore.delete(deal.value.id);
    useAlert(t('CRM.DEAL_DETAIL.DELETE_SUCCESS'));
    goBack();
  } catch (error) {
    useAlert(error.message || t('CRM.DEAL_DETAIL.DELETE_ERROR'));
  }
};

const loadDeal = async () => {
  try {
    await dealsStore.show(dealId.value);
  } catch {
    // Without the deal the page shows its own not-found state.
    if (deal.value) useAlert(t('CRM.DEAL_DETAIL.LOAD_ERROR'));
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

watch(
  [() => route.query.tab, tabs],
  ([tab, availableTabs]) => {
    activeTab.value = availableTabs.some(item => item.value === tab)
      ? tab
      : 'details';
  },
  { immediate: true }
);

// Coming back to the tab refetches the deal so external edits show up.
useCrmRefreshOnFocus(loadDeal);
</script>

<template>
  <DetailsPageLayout
    v-if="deal || isLoading"
    v-model:active-tab="activeTab"
    :back-label="
      route.query.review
        ? t('CRM.PIPELINE.REVIEW.BACK')
        : t('CRM.DEAL_DETAIL.BACK')
    "
    :is-loading="isLoading"
    :tabs="tabs"
    @back="goBack"
  >
    <template #header>
      <div v-if="deal" class="flex flex-wrap items-start justify-between gap-3">
        <div class="flex flex-col min-w-0 gap-1">
          <div class="flex flex-wrap items-center min-w-0 gap-2">
            <h1
              class="mb-0 text-lg font-semibold [overflow-wrap:anywhere] text-n-slate-12"
            >
              {{ deal.name }}
            </h1>
            <DealStatusBadge :status="deal.status" />
          </div>
          <span
            class="text-sm tabular-nums [overflow-wrap:anywhere] text-n-slate-11"
          >
            {{ formatDealValue(deal.value, deal.currency) }}
            <template v-if="deal.contact?.name">
              · {{ deal.contact.name }}
            </template>
          </span>
        </div>
        <DealHeaderActions
          :deal="deal"
          :stages="openStages"
          :loss-reasons="lossReasons"
          @edit="handleEdit"
          @delete="handleDelete"
        />
      </div>
    </template>

    <template v-if="deal">
      <DetailsTab v-show="activeTab === 'details'" :deal="deal" />
      <TasksTab v-if="activeTab === 'tasks'" :deal-id="deal.id" />
      <CommercialTab
        v-if="activeTab === 'commercial'"
        :key="deal.id"
        :deal-id="deal.id"
        :show-proposals="showProposals"
        :show-pix="showPix"
        :show-finance="showFinance"
      />
      <ConversationsTab
        v-show="activeTab === 'conversations'"
        :deal-id="deal.id"
      />
      <TimelineTab v-if="activeTab === 'history'" :deal="deal" />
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
