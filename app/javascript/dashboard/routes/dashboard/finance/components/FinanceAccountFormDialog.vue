<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import FinanceAccountForm from './FinanceAccountForm.vue';

defineProps({
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const financeAccount = ref(null);

// `financeAccount` is null for creation; pass an existing one to edit it.
const open = ({ financeAccount: accountToEdit = null } = {}) => {
  financeAccount.value = accountToEdit;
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
      financeAccount?.id
        ? t('FINANCE.ACCOUNTS.FORM.EDIT_TITLE')
        : t('FINANCE.ACCOUNTS.FORM.CREATE_TITLE')
    "
  >
    <FinanceAccountForm
      :finance-account="financeAccount"
      :is-submitting="isSubmitting"
      @submit="emit('submit', $event)"
      @cancel="close"
    />
  </SidePanel>
</template>
