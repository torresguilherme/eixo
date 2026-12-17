<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { CRM_DEAL_STATUSES } from 'dashboard/helper/crm/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import LoseDealDialog from './LoseDealDialog.vue';
import ReopenDealDialog from './ReopenDealDialog.vue';

// What gets done to a deal most often (move it, close it) sits in the page
// header, one click away, instead of in a tab at the end of the page.
const props = defineProps({
  deal: { type: Object, required: true },
  // Open stages of the deal's pipeline.
  stages: { type: Array, default: () => [] },
  lossReasons: { type: Array, default: () => [] },
});

const emit = defineEmits(['edit', 'deleted']);

const { t } = useI18n();
const dealsStore = useCrmDealsStore();
const { isAdmin } = useAdmin();

const loseDialogRef = ref(null);
const reopenDialogRef = ref(null);

const isOpen = computed(() => props.deal.status === CRM_DEAL_STATUSES.OPEN);
const uiFlags = computed(() => dealsStore.getUIFlags);

const stageOptions = computed(() =>
  props.stages.map(stage => ({ value: stage.id, label: stage.name }))
);

const handleStageChange = async stageId => {
  if (!stageId || stageId === props.deal.pipelineStageId) return;
  try {
    await dealsStore.move(props.deal.id, { pipelineStageId: Number(stageId) });
    useAlert(t('CRM.PIPELINE.MOVE_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('CRM.PIPELINE.MOVE_ERROR'));
  }
};

const handleWon = async () => {
  try {
    await dealsStore.close(props.deal.id, { status: CRM_DEAL_STATUSES.WON });
    useAlert(t('CRM.DEAL_DETAIL.WON_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('CRM.DEAL_DETAIL.ACTION_ERROR'));
  }
};

const handleLose = async payload => {
  try {
    await dealsStore.close(props.deal.id, {
      status: CRM_DEAL_STATUSES.LOST,
      ...payload,
    });
    useAlert(t('CRM.DEAL_DETAIL.LOST_SUCCESS'));
    loseDialogRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('CRM.DEAL_DETAIL.ACTION_ERROR'));
  }
};

const handleReopen = async payload => {
  try {
    await dealsStore.reopen(props.deal.id, payload);
    useAlert(t('CRM.DEAL_DETAIL.REOPEN_SUCCESS'));
    reopenDialogRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('CRM.DEAL_DETAIL.ACTION_ERROR'));
  }
};

const handleDelete = async () => {
  try {
    await dealsStore.delete(props.deal.id);
    useAlert(t('CRM.DEAL_DETAIL.DELETE_SUCCESS'));
    emit('deleted');
  } catch (error) {
    useAlert(error.message || t('CRM.DEAL_DETAIL.DELETE_ERROR'));
  }
};
</script>

<template>
  <div class="flex flex-wrap items-center gap-2">
    <Select
      v-if="isOpen && stageOptions.length"
      size="sm"
      :model-value="deal.pipelineStageId"
      :options="stageOptions"
      :aria-label="t('CRM.DEAL_DETAIL.FIELDS.STAGE')"
      @update:model-value="handleStageChange"
    />
    <template v-if="isOpen">
      <Button
        size="sm"
        color="teal"
        variant="faded"
        icon="i-lucide-trophy"
        :label="t('CRM.DEAL_DETAIL.ACTIONS.WON_SHORT')"
        :is-loading="uiFlags.closingItem"
        @click="handleWon"
      />
      <Button
        size="sm"
        color="ruby"
        variant="faded"
        icon="i-lucide-circle-x"
        :label="t('CRM.DEAL_DETAIL.ACTIONS.LOST_SHORT')"
        @click="loseDialogRef?.open()"
      />
    </template>
    <Button
      v-else
      size="sm"
      variant="faded"
      color="slate"
      icon="i-lucide-rotate-ccw"
      :label="t('CRM.DEAL_DETAIL.ACTIONS.REOPEN')"
      @click="reopenDialogRef?.open()"
    />
    <Button
      size="sm"
      variant="outline"
      color="slate"
      icon="i-lucide-pencil"
      :label="t('CRM.DEAL_DETAIL.EDIT')"
      @click="emit('edit')"
    />
    <ConfirmButton
      v-if="isAdmin"
      size="sm"
      variant="ghost"
      color="slate"
      confirm-color="ruby"
      icon="i-lucide-trash-2"
      :is-loading="uiFlags.deletingItem"
      :aria-label="t('CRM.DEAL_DETAIL.ACTIONS.DELETE')"
      :title="t('CRM.DEAL_DETAIL.ACTIONS.DELETE')"
      @click="handleDelete"
    />

    <LoseDealDialog
      ref="loseDialogRef"
      :loss-reasons="lossReasons"
      :is-submitting="uiFlags.closingItem"
      @submit="handleLose"
    />
    <ReopenDealDialog
      ref="reopenDialogRef"
      :stages="stages"
      :is-submitting="uiFlags.reopeningItem"
      @submit="handleReopen"
    />
  </div>
</template>
