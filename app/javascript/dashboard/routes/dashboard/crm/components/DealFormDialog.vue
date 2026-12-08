<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import DealForm from './DealForm.vue';

defineProps({
  pipelines: { type: Array, default: () => [] },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const deal = ref(null);
const defaultPipelineId = ref('');
const defaultStageId = ref('');

// `deal` is null for creation; pass an existing deal to edit it.
const open = ({
  deal: dealToEdit = null,
  pipelineId = '',
  stageId = '',
} = {}) => {
  deal.value = dealToEdit;
  defaultPipelineId.value = pipelineId;
  defaultStageId.value = stageId;
  panelRef.value?.open();
};

const close = () => panelRef.value?.close();

const handleSubmit = payload => emit('submit', payload);

defineExpose({ open, close });
</script>

<template>
  <SidePanel
    ref="panelRef"
    width="2xl"
    :title="deal?.id ? t('CRM.FORM.EDIT_TITLE') : t('CRM.FORM.CREATE_TITLE')"
  >
    <DealForm
      :deal="deal"
      :pipelines="pipelines"
      :default-pipeline-id="defaultPipelineId"
      :default-stage-id="defaultStageId"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
      @cancel="close"
    />
  </SidePanel>
</template>
