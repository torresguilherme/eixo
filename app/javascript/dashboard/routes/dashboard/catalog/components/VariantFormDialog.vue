<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import VariantForm from './VariantForm.vue';

defineProps({
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const variant = ref(null);

const open = ({ variant: variantToEdit = null } = {}) => {
  variant.value = variantToEdit;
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
      variant?.id
        ? t('CATALOG.VARIANTS.FORM.EDIT_TITLE')
        : t('CATALOG.VARIANTS.FORM.CREATE_TITLE')
    "
  >
    <VariantForm
      :variant="variant"
      :is-submitting="isSubmitting"
      @submit="payload => emit('submit', payload)"
      @cancel="close"
    />
  </SidePanel>
</template>
