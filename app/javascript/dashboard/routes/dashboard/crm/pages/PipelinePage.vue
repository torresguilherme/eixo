<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useAlert } from 'dashboard/composables';
import { useCrmRefreshOnFocus } from 'dashboard/composables/crm/useCrmRefreshOnFocus';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { useCrmDealLossReasonsStore } from 'dashboard/stores/crm/dealLossReasons';
import { CRM_STAGE_TYPES } from 'dashboard/helper/crm/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';

import CrmPageLayout from '../components/CrmPageLayout.vue';
import KanbanBoard from '../components/KanbanBoard.vue';
import PipelineTemplatePicker from '../components/PipelineTemplatePicker.vue';
import DealFormDialog from '../components/DealFormDialog.vue';
import LoseDealDialog from '../components/deal-detail/LoseDealDialog.vue';

const route = useRoute();
const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const { isAdmin } = useAdmin();

const pipelinesStore = useCrmPipelinesStore();
const dealsStore = useCrmDealsStore();
const lossReasonsStore = useCrmDealLossReasonsStore();

const boardRef = ref(null);
const formRef = ref(null);
const loseDialogRef = ref(null);
const pendingLostMove = ref(null);
const selectedPipelineId = ref(Number(route.query.pipelineId) || null);

const pipelines = computed(() => pipelinesStore.getPipelines);
const activePipeline = computed(
  () =>
    pipelinesStore.getPipeline(selectedPipelineId.value) ||
    pipelinesStore.getDefaultPipeline
);
const stages = computed(() => activePipeline.value?.pipelineStages || []);
const deals = computed(() => dealsStore.getDeals);

const pipelineOptions = computed(() =>
  pipelines.value.map(pipeline => ({
    value: pipeline.id,
    label: pipeline.name,
  }))
);

const isInitialLoading = computed(
  () => pipelinesStore.getUIFlags.fetchingList && !pipelines.value.length
);
const isBoardLoading = computed(() => dealsStore.getUIFlags.fetchingList);
const isSubmitting = computed(
  () => dealsStore.getUIFlags.creatingItem || dealsStore.getUIFlags.updatingItem
);
const hasPipelines = computed(() => pipelines.value.length > 0);
// A pipeline without stages has no board to show: offer the templates instead.
const hasStages = computed(() => stages.value.length > 0);
const lossReasons = computed(() => lossReasonsStore.getLossReasons);
const isMoving = computed(() => dealsStore.getUIFlags.movingItem);

const loadDeals = async (pipelineId, options = {}) => {
  try {
    // The board shows the whole pipeline, so load every page rather than the
    // first 25 deals the paginated index returns by default.
    await dealsStore.fetchAll({ pipelineId }, options);
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
  }
};

const initialize = async () => {
  try {
    await Promise.all([
      pipelinesStore.ensureLoaded(),
      lossReasonsStore.ensureLoaded(),
    ]);
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
    return;
  }
  const pipelineId =
    selectedPipelineId.value || pipelinesStore.getDefaultPipeline?.id;
  selectedPipelineId.value = pipelineId || null;
  if (pipelineId) {
    pipelinesStore.setActivePipelineId(pipelineId);
    await loadDeals(pipelineId);
  }
};

// Coming back to the tab refetches the board so deals moved elsewhere show up.
useCrmRefreshOnFocus(() => {
  if (selectedPipelineId.value) {
    loadDeals(selectedPipelineId.value, { silent: true });
  }
});

const handlePipelineChange = async value => {
  selectedPipelineId.value = Number(value);
  pipelinesStore.setActivePipelineId(selectedPipelineId.value);
  router.replace({
    query: { ...route.query, pipelineId: selectedPipelineId.value },
  });
  await loadDeals(selectedPipelineId.value);
};

const handleTemplateCreated = async pipeline => {
  await handlePipelineChange(pipeline.id);
};

const moveDealToStage = async (deal, stage, extra = {}) => {
  try {
    await dealsStore.move(deal.id, { pipelineStageId: stage.id, ...extra });
    useAlert(t('CRM.PIPELINE.MOVE_SUCCESS'));
    return true;
  } catch (error) {
    // Undo the optimistic drag by rebuilding the board from the store.
    boardRef.value?.rebuild();
    useAlert(error.message || t('CRM.PIPELINE.MOVE_ERROR'));
    return false;
  }
};

const handleMove = async (deal, stage) => {
  // Closing a deal as lost requires a reason, so capture it first.
  if (stage.stageType === CRM_STAGE_TYPES.LOST) {
    boardRef.value?.rebuild();
    pendingLostMove.value = { deal, stage };
    loseDialogRef.value?.open();
    return;
  }

  await moveDealToStage(deal, stage);
};

const handleReorder = async ({ stage, dealIds }) => {
  try {
    await dealsStore.reorder({ pipelineStageId: stage.id, dealIds });
  } catch (error) {
    // Undo the optimistic drag by rebuilding the board from the store.
    boardRef.value?.rebuild();
    useAlert(error.message || t('CRM.PIPELINE.REORDER_ERROR'));
  }
};

const handleLostMoveSubmit = async payload => {
  const pending = pendingLostMove.value;
  if (!pending) return;

  const moved = await moveDealToStage(pending.deal, pending.stage, payload);
  if (moved) {
    loseDialogRef.value?.close();
    pendingLostMove.value = null;
  }
};

const handleAddDeal = stage => {
  formRef.value?.open({
    // The board shows activePipeline even before selectedPipelineId is set.
    pipelineId: activePipeline.value?.id,
    stageId: stage?.id,
  });
};

const handleDealClick = deal => {
  router.push(accountScopedRoute('crm_deal_detail_index', { dealId: deal.id }));
};

const handleSubmit = async payload => {
  try {
    if (payload.id) {
      await dealsStore.update({ id: payload.id, ...payload });
      useAlert(t('CRM.FORM.UPDATE_SUCCESS'));
    } else {
      await dealsStore.create(payload);
      useAlert(t('CRM.FORM.CREATE_SUCCESS'));
    }
    formRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('CRM.FORM.SAVE_ERROR'));
  }
};

onMounted(initialize);
</script>

<template>
  <CrmPageLayout
    :title="t('CRM.PIPELINE.TITLE')"
    :subtitle="t('CRM.PIPELINE.SUBTITLE')"
  >
    <template #actions>
      <Select
        v-if="pipelineOptions.length"
        :key="selectedPipelineId"
        :model-value="selectedPipelineId"
        :options="pipelineOptions"
        :aria-label="t('CRM.PIPELINE.SELECTOR_LABEL')"
        @update:model-value="handlePipelineChange"
      />
      <Button
        v-if="hasPipelines && hasStages"
        color="blue"
        icon="i-lucide-plus"
        :label="t('CRM.PIPELINE.ADD_DEAL')"
        @click="handleAddDeal()"
      />
    </template>

    <div
      v-if="isInitialLoading"
      class="flex items-center justify-center h-full"
    >
      <Spinner />
    </div>

    <PipelineTemplatePicker
      v-else-if="!hasPipelines || !hasStages"
      :key="hasPipelines ? activePipeline?.id : 'new'"
      :is-admin="isAdmin"
      :pipeline="hasPipelines ? activePipeline : null"
      @created="handleTemplateCreated"
      @customize="router.push(accountScopedRoute('crm_settings_index'))"
    />

    <div v-else class="relative h-full">
      <div
        v-if="isBoardLoading"
        class="absolute inset-0 z-10 flex items-center justify-center bg-n-surface-1"
      >
        <Spinner />
      </div>
      <KanbanBoard
        ref="boardRef"
        :stages="stages"
        :deals="deals"
        @move="handleMove"
        @reorder="handleReorder"
        @add-deal="handleAddDeal"
        @deal-click="handleDealClick"
      />
    </div>

    <DealFormDialog
      ref="formRef"
      :pipelines="pipelines"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
    <LoseDealDialog
      ref="loseDialogRef"
      :loss-reasons="lossReasons"
      :is-submitting="isMoving"
      @submit="handleLostMoveSubmit"
    />
  </CrmPageLayout>
</template>
