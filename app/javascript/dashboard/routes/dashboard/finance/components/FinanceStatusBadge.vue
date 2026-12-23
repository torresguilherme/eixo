<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import {
  situationColor,
  situationLabelKey,
} from 'dashboard/helper/finance/constants';

// Says the situation from the side of the money: "to receive" and "received" for income,
// "to pay" and "paid" for expenses, and "overdue" when the date passed.
const props = defineProps({
  status: { type: String, default: 'planned' },
  kind: { type: String, default: 'income' },
  overdue: { type: Boolean, default: false },
});

const { t } = useI18n();

const situation = computed(() => ({
  status: props.status,
  kind: props.kind,
  overdue: props.overdue,
}));
const label = computed(() => t(situationLabelKey(situation.value)));
const color = computed(() => situationColor(situation.value));
</script>

<template>
  <WootLabel compact :label="label" :color="color" />
</template>
