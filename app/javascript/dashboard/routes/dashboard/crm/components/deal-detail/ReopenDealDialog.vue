<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';

const props = defineProps({
  stages: { type: Array, default: () => [] },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const dialogRef = ref(null);
const pipelineStageId = ref('');
const note = ref('');

const stageOptions = computed(() =>
  props.stages.map(stage => ({ value: stage.id, label: stage.name }))
);

const open = () => {
  pipelineStageId.value = '';
  note.value = '';
  dialogRef.value?.open();
};

const close = () => dialogRef.value?.close();

const handleConfirm = () => {
  emit('submit', {
    pipelineStageId: pipelineStageId.value || undefined,
    note: note.value || undefined,
  });
};

defineExpose({ open, close });
</script>

<template>
  <Dialog
    ref="dialogRef"
    width="md"
    :title="t('CRM.DEAL_DETAIL.REOPEN_DIALOG.TITLE')"
    :description="t('CRM.DEAL_DETAIL.REOPEN_DIALOG.DESCRIPTION')"
    :confirm-button-label="t('CRM.DEAL_DETAIL.REOPEN_DIALOG.SUBMIT')"
    :is-loading="isSubmitting"
    @confirm="handleConfirm"
  >
    <div class="flex flex-col gap-4">
      <div class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.DEAL_DETAIL.REOPEN_DIALOG.STAGE') }}
        </span>
        <Select
          v-model="pipelineStageId"
          :options="stageOptions"
          :placeholder="t('CRM.COMMON.SELECT')"
          :aria-label="t('CRM.DEAL_DETAIL.REOPEN_DIALOG.STAGE')"
          class="w-full"
        />
      </div>
      <TextArea
        v-model="note"
        :label="t('CRM.DEAL_DETAIL.REOPEN_DIALOG.NOTE')"
        :max-length="255"
        show-character-count
      />
    </div>
  </Dialog>
</template>
