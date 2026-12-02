<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import FinanceCategoryForm from './FinanceCategoryForm.vue';

defineProps({
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const category = ref(null);

// `category` is null for creation; pass an existing category to edit it.
const open = ({ category: categoryToEdit = null } = {}) => {
  category.value = categoryToEdit;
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
      category?.id
        ? t('FINANCE.CATEGORIES.FORM.EDIT_TITLE')
        : t('FINANCE.CATEGORIES.FORM.CREATE_TITLE')
    "
  >
    <FinanceCategoryForm
      :category="category"
      :is-submitting="isSubmitting"
      @submit="emit('submit', $event)"
      @cancel="close"
    />
  </SidePanel>
</template>
