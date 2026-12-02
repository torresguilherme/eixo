<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import {
  statusColor,
  statusLabelKey,
} from 'dashboard/helper/consultations/constants';

const props = defineProps({
  status: { type: String, default: 'scheduled' },
});

const { t } = useI18n();

const label = computed(() => t(statusLabelKey(props.status)));
const color = computed(() => statusColor(props.status));
</script>

<template>
  <WootLabel compact :label="label" :color="color" />
</template>
