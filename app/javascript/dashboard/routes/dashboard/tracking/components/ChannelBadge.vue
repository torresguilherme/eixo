<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import {
  channelColor,
  channelLabelKey,
} from 'dashboard/helper/tracking/constants';

const props = defineProps({
  channel: { type: String, default: '' },
});

const { t } = useI18n();

const label = computed(() => t(channelLabelKey(props.channel)));
const color = computed(() => channelColor(props.channel));
</script>

<template>
  <WootLabel compact :label="label" :color="color" />
</template>
