<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import ProposalEmailForm from './ProposalEmailForm.vue';

defineProps({
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const proposal = ref(null);

const open = ({ proposal: proposalToSend = null } = {}) => {
  proposal.value = proposalToSend;
  panelRef.value?.open();
};

const close = () => panelRef.value?.close();

defineExpose({ open, close });
</script>

<template>
  <SidePanel
    ref="panelRef"
    width="2xl"
    :title="t('PROPOSALS.DETAIL.EMAIL.TITLE')"
  >
    <ProposalEmailForm
      :proposal="proposal"
      :is-submitting="isSubmitting"
      @submit="emit('submit', $event)"
      @cancel="close"
    />
  </SidePanel>
</template>
