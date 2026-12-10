<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import TaskForm from './TaskForm.vue';

defineProps({
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const task = ref(null);
const dealId = ref('');

// `task` is null for creation; pass `dealId` to create it on a deal.
const open = ({ task: taskToEdit = null, dealId: forDeal = '' } = {}) => {
  task.value = taskToEdit;
  dealId.value = forDeal;
  panelRef.value?.open();
};

const close = () => panelRef.value?.close();

defineExpose({ open, close });
</script>

<template>
  <SidePanel
    ref="panelRef"
    width="xl"
    :title="
      task?.id
        ? t('CRM.TASKS.FORM.EDIT_TITLE')
        : t('CRM.TASKS.FORM.CREATE_TITLE')
    "
  >
    <TaskForm
      :task="task"
      :deal-id="dealId"
      :is-submitting="isSubmitting"
      @submit="payload => emit('submit', payload)"
      @cancel="close"
    />
  </SidePanel>
</template>
