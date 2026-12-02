<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import CalendarEventForm from './CalendarEventForm.vue';

defineProps({
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();

const panelRef = ref(null);
const event = ref(null);

// `event` is null for creation; pass an existing event to edit it.
const open = ({ event: eventToEdit = null } = {}) => {
  event.value = eventToEdit;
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
      event?.id
        ? t('CALENDAR.EVENTS.FORM.EDIT_TITLE')
        : t('CALENDAR.EVENTS.FORM.CREATE_TITLE')
    "
  >
    <CalendarEventForm
      :event="event"
      :is-submitting="isSubmitting"
      @submit="emit('submit', $event)"
      @cancel="close"
    />
  </SidePanel>
</template>
