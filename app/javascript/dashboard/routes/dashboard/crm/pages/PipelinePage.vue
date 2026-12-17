<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useAlert } from 'dashboard/composables';
import { useMapGetter } from 'dashboard/composables/store';
import { useCrmRefreshOnFocus } from 'dashboard/composables/crm/useCrmRefreshOnFocus';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { useCrmDealLossReasonsStore } from 'dashboard/stores/crm/dealLossReasons';
import {
  CRM_DEAL_STATUSES,
  CRM_DEALS_MAX_PAGES,
  CRM_DEALS_PER_PAGE,
  CRM_STAGE_TYPES,
  DEFAULT_DEAL_CURRENCY,
} from 'dashboard/helper/crm/constants';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';
import { matchesDealReview } from 'dashboard/helper/crm/dealCardInsights';

import Button from 'dashboard/components-next/button/Button.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import SkeletonBlock from 'dashboard/components-next/skeleton/SkeletonBlock.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import KanbanBoard from '../components/KanbanBoard.vue';
import PipelineTemplatePicker from '../components/PipelineTemplatePicker.vue';
import AutoDealToggle from '../components/AutoDealToggle.vue';
import DealFormDialog from '../components/DealFormDialog.vue';
import LoseDealDialog from '../components/deal-detail/LoseDealDialog.vue';
import DealPreviewPanel from '../components/DealPreviewPanel.vue';

const route = useRoute();
const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const { isAdmin } = useAdmin();

const pipelinesStore = useCrmPipelinesStore();
const dealsStore = useCrmDealsStore();
const lossReasonsStore = useCrmDealLossReasonsStore();

const boardRef = ref(null);
const previewRef = ref(null);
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
const allDeals = computed(() =>
  dealsStore.getDeals.filter(
    deal => deal.pipelineId === activePipeline.value?.id
  )
);
const currentUser = useMapGetter('getCurrentUser');

// Board filters, applied in the browser over the deals already loaded.
const search = ref('');
const onlyMine = ref(false);
const showClosed = ref(false);
const reviewOptions = computed(() => [
  { value: '', label: t('CRM.PIPELINE.REVIEW.ALL_DEALS') },
  { value: 'attention', label: t('CRM.PIPELINE.REVIEW.ATTENTION') },
  { value: 'overdue', label: t('CRM.PIPELINE.REVIEW.OVERDUE') },
  { value: 'no_next_step', label: t('CRM.PIPELINE.REVIEW.NO_NEXT_STEP') },
  { value: 'stalled', label: t('CRM.PIPELINE.REVIEW.STALLED') },
  { value: 'open', label: t('CRM.PIPELINE.REVIEW.OPEN') },
]);
const review = computed(
  () =>
    reviewOptions.value.find(option => option.value === route.query.review)
      ?.value || ''
);
const openStages = computed(() =>
  stages.value.filter(stage => stage.stageType === CRM_STAGE_TYPES.OPEN)
);
const stageOptions = computed(() => [
  { value: '', label: t('CRM.PIPELINE.REVIEW.ALL_STAGES') },
  ...openStages.value.map(stage => ({
    value: String(stage.id),
    label: stage.name,
  })),
]);
const reviewStage = computed(() =>
  openStages.value.find(stage => String(stage.id) === route.query.stageId)
);
const isFiltered = computed(() =>
  Boolean(search.value.trim() || onlyMine.value || review.value)
);
const deals = computed(() => {
  const query = search.value.trim().toLowerCase();
  const now = Date.now();
  return allDeals.value.filter(deal => {
    if (onlyMine.value && deal.assigneeId !== currentUser.value?.id) {
      return false;
    }
    if (review.value) {
      if (reviewStage.value && deal.pipelineStageId !== reviewStage.value.id)
        return false;
      if (!matchesDealReview(deal, review.value, now)) return false;
    }
    if (!query) return true;
    return [
      deal.name,
      deal.contact?.name,
      deal.contact?.email,
      deal.company?.name,
    ]
      .filter(Boolean)
      .some(text => text.toLowerCase().includes(query));
  });
});

// "12 abertas · R$ 45.000": what is still in play, one total per currency.
const openSummary = computed(() => {
  const open = deals.value.filter(
    deal => deal.status === CRM_DEAL_STATUSES.OPEN
  );
  const totals = new Map();
  open.forEach(deal => {
    const currency = deal.currency || DEFAULT_DEAL_CURRENCY;
    totals.set(
      currency,
      (totals.get(currency) || 0) + (Number(deal.value) || 0)
    );
  });
  return {
    count: open.length,
    value: [...totals.entries()]
      .map(([currency, amount]) => formatDealValue(amount, currency))
      .join(' · '),
  };
});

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
const boardLimit = CRM_DEALS_MAX_PAGES * CRM_DEALS_PER_PAGE;
const isBoardIncomplete = computed(
  () => dealsStore.getMeta.totalCount > boardLimit
);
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
  const pipelineId = activePipeline.value?.id;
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
    query: {
      ...route.query,
      pipelineId: selectedPipelineId.value,
      stageId: undefined,
    },
  });
  await loadDeals(selectedPipelineId.value);
};

const changeReview = value =>
  router.replace({
    query: {
      ...route.query,
      review: value || undefined,
      stageId: value ? route.query.stageId : undefined,
    },
  });

const changeReviewStage = value =>
  router.replace({ query: { ...route.query, stageId: value || undefined } });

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

const handleQuickAdd = async ({ stage, name, value }) => {
  try {
    await dealsStore.create({
      name,
      value,
      pipelineId: activePipeline.value?.id,
      pipelineStageId: stage.id,
    });
    useAlert(t('CRM.FORM.CREATE_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('CRM.FORM.SAVE_ERROR'));
  }
};

const handleDealClick = deal => {
  const reviewQuery = review.value
    ? {
        review: review.value,
        pipelineId: deal.pipelineId,
        stageId: reviewStage.value?.id,
      }
    : undefined;
  const stageDeals = deals.value.filter(
    item => item.pipelineStageId === deal.pipelineStageId
  );
  previewRef.value?.open(deal, stageDeals, reviewQuery);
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
  <ModulePageLayout
    :title="t('CRM.PIPELINE.TITLE')"
    :subtitle="t('CRM.PIPELINE.SUBTITLE')"
  >
    <template #actions>
      <Select
        v-if="pipelineOptions.length"
        :key="selectedPipelineId"
        size="sm"
        :model-value="selectedPipelineId"
        :options="pipelineOptions"
        :aria-label="t('CRM.PIPELINE.SELECTOR_LABEL')"
        @update:model-value="handlePipelineChange"
      />
      <Button
        v-if="hasPipelines && hasStages"
        size="sm"
        color="blue"
        icon="i-lucide-plus"
        :label="t('CRM.PIPELINE.ADD_DEAL')"
        @click="handleAddDeal()"
      />
    </template>

    <div
      v-if="isInitialLoading"
      class="flex h-full gap-3 p-3 overflow-hidden sm:px-6"
      role="status"
      :aria-label="t('CRM.PIPELINE.LOADING')"
    >
      <div
        v-for="column in 4"
        :key="column"
        class="flex flex-col gap-2 p-2 rounded-lg w-[17rem] min-w-[17rem] bg-n-alpha-1"
      >
        <SkeletonBlock class="w-24 h-4 m-1" />
        <SkeletonBlock v-for="card in 5 - column" :key="card" class="h-20" />
      </div>
    </div>

    <PipelineTemplatePicker
      v-else-if="!hasPipelines || !hasStages"
      :key="hasPipelines ? activePipeline?.id : 'new'"
      :is-admin="isAdmin"
      :pipeline="hasPipelines ? activePipeline : null"
      @created="handleTemplateCreated"
      @customize="router.push(accountScopedRoute('crm_settings_index'))"
    />

    <div v-else class="relative flex flex-col h-full">
      <div
        class="flex flex-wrap items-center gap-2 px-4 pt-3 text-sm sm:px-6 text-n-slate-11"
      >
        <label
          class="flex items-center gap-2 h-8 px-2 rounded-lg bg-n-alpha-1 w-full sm:w-64"
        >
          <span class="i-lucide-search size-4 shrink-0 text-n-slate-10" />
          <input
            v-model="search"
            type="search"
            :placeholder="t('CRM.PIPELINE.SEARCH')"
            :aria-label="t('CRM.PIPELINE.SEARCH')"
            class="flex-1 min-w-0 h-full p-0 mb-0 text-sm bg-transparent border-0 outline-none text-n-slate-12"
          />
        </label>
        <Button
          size="sm"
          :variant="onlyMine ? 'faded' : 'ghost'"
          :color="onlyMine ? 'blue' : 'slate'"
          icon="i-lucide-user-round"
          :label="t('CRM.PIPELINE.ONLY_MINE')"
          :aria-pressed="onlyMine"
          @click="onlyMine = !onlyMine"
        />
        <Button
          v-if="!review"
          size="sm"
          :variant="showClosed ? 'faded' : 'ghost'"
          :color="showClosed ? 'blue' : 'slate'"
          icon="i-lucide-archive"
          :label="t('CRM.PIPELINE.SHOW_CLOSED')"
          :aria-pressed="showClosed"
          @click="showClosed = !showClosed"
        />
        <Select
          size="sm"
          :model-value="review"
          :options="reviewOptions"
          :aria-label="t('CRM.PIPELINE.REVIEW.LABEL')"
          @update:model-value="changeReview"
        />
        <Select
          v-if="review && openStages.length > 1"
          size="sm"
          :model-value="reviewStage ? String(reviewStage.id) : ''"
          :options="stageOptions"
          :aria-label="t('CRM.PIPELINE.REVIEW.STAGE')"
          @update:model-value="changeReviewStage"
        />
        <AutoDealToggle
          v-if="isAdmin && activePipeline"
          :pipeline="activePipeline"
          class="ml-2"
        />
        <span class="ml-auto">
          {{
            t(
              'CRM.PIPELINE.OPEN_SUMMARY',
              { count: openSummary.count },
              openSummary.count
            )
          }}
          <strong v-if="openSummary.count" class="text-n-slate-12">
            · {{ openSummary.value }}
          </strong>
        </span>
      </div>
      <p
        v-if="review && !isBoardLoading && isBoardIncomplete"
        class="px-4 pt-3 mb-0 text-sm sm:px-6 text-n-slate-11"
        role="status"
      >
        {{ t('CRM.PIPELINE.REVIEW.PARTIAL', { count: boardLimit }) }}
      </p>
      <p
        v-else-if="review && !isBoardLoading && !deals.length"
        class="px-4 pt-3 mb-0 text-sm sm:px-6 text-n-slate-11"
      >
        {{ t('CRM.PIPELINE.REVIEW.EMPTY') }}
      </p>
      <div
        v-if="isBoardLoading"
        class="absolute inset-0 z-10 flex items-center justify-center bg-n-surface-1"
      >
        <Spinner />
      </div>
      <KanbanBoard
        ref="boardRef"
        class="flex-1 min-h-0"
        :stages="stages"
        :deals="deals"
        :is-filtered="isFiltered"
        :show-closed="showClosed && !review"
        @quick-add="handleQuickAdd"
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
    <DealPreviewPanel ref="previewRef" />
    <LoseDealDialog
      ref="loseDialogRef"
      :loss-reasons="lossReasons"
      :is-submitting="isMoving"
      @submit="handleLostMoveSubmit"
    />
  </ModulePageLayout>
</template>
