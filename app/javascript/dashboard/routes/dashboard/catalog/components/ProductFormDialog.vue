<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import ProductForm from './ProductForm.vue';

defineProps({
  categories: { type: Array, default: () => [] },
  suppliers: { type: Array, default: () => [] },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const product = ref(null);

// `product` is null for creation; pass an existing product to edit it.
const open = ({ product: productToEdit = null } = {}) => {
  product.value = productToEdit;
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
      product?.id
        ? t('CATALOG.FORM.EDIT_TITLE')
        : t('CATALOG.FORM.CREATE_TITLE')
    "
  >
    <ProductForm
      :product="product"
      :categories="categories"
      :suppliers="suppliers"
      :is-submitting="isSubmitting"
      @submit="payload => emit('submit', payload)"
      @cancel="close"
    />
  </SidePanel>
</template>
