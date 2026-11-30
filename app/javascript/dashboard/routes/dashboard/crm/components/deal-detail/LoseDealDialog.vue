<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';

const props = defineProps({
  lossReasons: { type: Array, default: () => [] },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const dialogRef = ref(null);
const lostReasonId = ref('');
const note = ref('');

const reasonOptions = computed(() =>
  props.lossReasons.map(reason => ({ value: reason.id, label: reason.name }))
);

const canConfirm = computed(() => Boolean(lostReasonId.value));

const open = () => {
  lostReasonId.value = '';
  note.value = '';
  dialogRef.value?.open();
};

const close = () => dialogRef.value?.close();

const handleConfirm = () => {
  emit('submit', {
    lostReasonId: lostReasonId.value || undefined,
    note: note.value || undefined,
  });
};

defineExpose({ open, close });
</script>

<template>
  <Dialog
    ref="dialogRef"
    type="alert"
    width="md"
    :title="t('CRM.DEAL_DETAIL.LOSE_DIALOG.TITLE')"
    :description="t('CRM.DEAL_DETAIL.LOSE_DIALOG.DESCRIPTION')"
    :confirm-button-label="t('CRM.DEAL_DETAIL.LOSE_DIALOG.SUBMIT')"
    :is-loading="isSubmitting"
    :disable-confirm-button="!canConfirm"
    @confirm="handleConfirm"
  >
    <div class="flex flex-col gap-4">
      <div class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.DEAL_DETAIL.LOSE_DIALOG.REASON') }}
        </span>
        <Select
          v-model="lostReasonId"
          :options="reasonOptions"
          :placeholder="t('CRM.COMMON.SELECT')"
          :aria-label="t('CRM.DEAL_DETAIL.LOSE_DIALOG.REASON')"
          :error="
            canConfirm ? '' : t('CRM.DEAL_DETAIL.LOSE_DIALOG.REASON_REQUIRED')
          "
          class="w-full"
        />
        <span
          v-if="!reasonOptions.length"
          class="text-xs text-n-slate-11"
        >
          {{ t('CRM.DEAL_DETAIL.LOSE_DIALOG.NO_REASONS') }}
        </span>
      </div>
      <TextArea
        v-model="note"
        :label="t('CRM.DEAL_DETAIL.LOSE_DIALOG.NOTE')"
        :max-length="255"
        show-character-count
      />
    </div>
  </Dialog>
</template>
