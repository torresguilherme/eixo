<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import FinanceTransactionForm from './FinanceTransactionForm.vue';

defineProps({
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const transaction = ref(null);

// `transaction` is null for creation; pass an existing one to edit it.
const open = ({ transaction: transactionToEdit = null } = {}) => {
  transaction.value = transactionToEdit;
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
      transaction?.id
        ? t('FINANCE.TRANSACTIONS.FORM.EDIT_TITLE')
        : t('FINANCE.TRANSACTIONS.FORM.CREATE_TITLE')
    "
  >
    <FinanceTransactionForm
      :transaction="transaction"
      :is-submitting="isSubmitting"
      @submit="emit('submit', $event)"
      @cancel="close"
    />
  </SidePanel>
</template>
