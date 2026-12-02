<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import DocumentForm from './DocumentForm.vue';

defineProps({
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const document = ref(null);

// `document` is null for creation; pass an existing document to edit it.
const open = ({ document: documentToEdit = null } = {}) => {
  document.value = documentToEdit;
  panelRef.value?.open();
};

const close = () => panelRef.value?.close();

defineExpose({ open, close });
</script>

<template>
  <SidePanel
    ref="panelRef"
    width="2xl"
    :title="
      document?.id
        ? t('PROPOSALS.DOCUMENTS.FORM.EDIT_TITLE')
        : t('PROPOSALS.DOCUMENTS.FORM.CREATE_TITLE')
    "
  >
    <DocumentForm
      :document="document"
      :is-submitting="isSubmitting"
      @submit="payload => emit('submit', payload)"
      @cancel="close"
    />
  </SidePanel>
</template>
