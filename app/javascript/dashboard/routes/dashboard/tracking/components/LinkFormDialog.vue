<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import LinkForm from './LinkForm.vue';

defineProps({
  campaigns: { type: Array, default: () => [] },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const link = ref(null);

// `link` is null for creation; pass an existing link to edit it.
const open = ({ link: linkToEdit = null } = {}) => {
  link.value = linkToEdit;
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
      link?.id
        ? t('TRACKING.LINKS.FORM.EDIT_TITLE')
        : t('TRACKING.LINKS.FORM.CREATE_TITLE')
    "
  >
    <LinkForm
      :link="link"
      :campaigns="campaigns"
      :is-submitting="isSubmitting"
      @submit="payload => emit('submit', payload)"
      @cancel="close"
    />
  </SidePanel>
</template>
