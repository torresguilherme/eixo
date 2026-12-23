<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import { syncErrorKey } from 'dashboard/helper/calendar/constants';

const props = defineProps({
  event: { type: Object, required: true },
});

const { t } = useI18n();

const isSynced = computed(() => Boolean(props.event.googleEventId));
const hasError = computed(() => Boolean(props.event.googleSyncError));

const color = computed(() => {
  if (hasError.value) return 'ruby';
  return isSynced.value ? 'teal' : 'slate';
});

const label = computed(() => {
  if (hasError.value) return t('CALENDAR.EVENTS.SYNC.ERROR');
  return isSynced.value
    ? t('CALENDAR.EVENTS.SYNC.SYNCED')
    : t('CALENDAR.EVENTS.SYNC.NOT_SYNCED');
});

const description = computed(() =>
  hasError.value ? t(syncErrorKey(props.event.googleSyncError)) : ''
);
</script>

<template>
  <WootLabel compact :label="{ title: label, description }" :color="color" />
</template>
