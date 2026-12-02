<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import ConsultationForm from './ConsultationForm.vue';

defineProps({
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const consultation = ref(null);

// `consultation` is null for creation; pass an existing one to edit it.
const open = ({ consultation: consultationToEdit = null } = {}) => {
  consultation.value = consultationToEdit;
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
      consultation?.id
        ? t('CONSULTATIONS.FORM.EDIT_TITLE')
        : t('CONSULTATIONS.FORM.CREATE_TITLE')
    "
  >
    <ConsultationForm
      :consultation="consultation"
      :is-submitting="isSubmitting"
      @submit="emit('submit', $event)"
      @cancel="close"
    />
  </SidePanel>
</template>
