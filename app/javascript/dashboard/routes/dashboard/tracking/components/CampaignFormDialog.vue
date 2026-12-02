<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import CampaignForm from './CampaignForm.vue';

defineProps({
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const campaign = ref(null);

// `campaign` is null for creation; pass an existing campaign to edit it.
const open = ({ campaign: campaignToEdit = null } = {}) => {
  campaign.value = campaignToEdit;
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
      campaign?.id
        ? t('TRACKING.CAMPAIGNS.FORM.EDIT_TITLE')
        : t('TRACKING.CAMPAIGNS.FORM.CREATE_TITLE')
    "
  >
    <CampaignForm
      :campaign="campaign"
      :is-submitting="isSubmitting"
      @submit="payload => emit('submit', payload)"
      @cancel="close"
    />
  </SidePanel>
</template>
