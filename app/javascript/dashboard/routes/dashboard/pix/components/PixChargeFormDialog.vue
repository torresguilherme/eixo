<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import PixChargeForm from './PixChargeForm.vue';

defineProps({
  isSubmitting: { type: Boolean, default: false },
  receiver: { type: Object, default: () => ({}) },
  proposalBound: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const charge = ref(null);

// `charge` is null for creation; pass an existing charge to edit it.
const open = ({ charge: chargeToEdit = null } = {}) => {
  charge.value = chargeToEdit;
  panelRef.value?.open();
};

const close = () => panelRef.value?.close();

defineExpose({ open, close });
</script>

<template>
  <SidePanel
    ref="panelRef"
    width="2xl"
    :title="charge?.id ? t('PIX.FORM.EDIT_TITLE') : t('PIX.FORM.CREATE_TITLE')"
  >
    <PixChargeForm
      :charge="charge"
      :is-submitting="isSubmitting"
      :receiver="receiver"
      :proposal-bound="proposalBound"
      @submit="emit('submit', { ...$event, id: charge?.id })"
      @cancel="close"
    />
  </SidePanel>
</template>
