<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import { kindColor, kindLabelKey } from 'dashboard/helper/calendar/constants';

const props = defineProps({
  kind: { type: String, default: 'meeting' },
});

const { t } = useI18n();

const label = computed(() => t(kindLabelKey(props.kind)));
const color = computed(() => kindColor(props.kind));
</script>

<template>
  <WootLabel compact :label="label" :color="color" />
</template>
