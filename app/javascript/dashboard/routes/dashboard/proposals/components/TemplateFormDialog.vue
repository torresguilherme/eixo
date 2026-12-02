<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import TemplateForm from './TemplateForm.vue';

defineProps({
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const template = ref(null);

// `template` is null for creation; pass an existing template to edit it.
const open = ({ template: templateToEdit = null } = {}) => {
  template.value = templateToEdit;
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
      template?.id
        ? t('PROPOSALS.TEMPLATES.FORM.EDIT_TITLE')
        : t('PROPOSALS.TEMPLATES.FORM.CREATE_TITLE')
    "
  >
    <TemplateForm
      :template="template"
      :is-submitting="isSubmitting"
      @submit="payload => emit('submit', payload)"
      @cancel="close"
    />
  </SidePanel>
</template>
