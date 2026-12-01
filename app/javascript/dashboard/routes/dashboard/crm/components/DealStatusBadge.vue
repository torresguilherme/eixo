<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import {
  CRM_DEAL_STATUSES,
  DEAL_STATUS_I18N_KEYS,
} from 'dashboard/helper/crm/constants';

const props = defineProps({
  status: { type: String, default: CRM_DEAL_STATUSES.OPEN },
});

const { t } = useI18n();

const STATUS_COLORS = {
  [CRM_DEAL_STATUSES.OPEN]: 'blue',
  [CRM_DEAL_STATUSES.WON]: 'teal',
  [CRM_DEAL_STATUSES.LOST]: 'ruby',
};

const label = computed(() =>
  t(DEAL_STATUS_I18N_KEYS[props.status] || DEAL_STATUS_I18N_KEYS.open)
);
const color = computed(() => STATUS_COLORS[props.status] || 'slate');
</script>

<template>
  <WootLabel compact :label="label" :color="color" />
</template>
