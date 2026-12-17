<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { usePixChargesStore } from 'dashboard/stores/pix/charges';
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

const chargesStore = usePixChargesStore();
// The charge goes ahead either way; a receiver that fails to save only means
// the next charge is typed again.
const handleSubmit = async ({ receiver, ...event }) => {
  emit('submit', { ...event, id: charge.value?.id });
  if (!receiver) return;
  try {
    await chargesStore.updateReceiver({ pix_receiver: receiver });
  } catch {
    useAlert(t('PIX.SETTINGS.SAVE_ERROR'));
  }
};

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
      @submit="handleSubmit"
      @cancel="close"
    />
  </SidePanel>
</template>
