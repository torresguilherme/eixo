<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import {
  PRODUCT_TYPES,
  PRODUCT_TYPE_COLORS,
  PRODUCT_TYPE_I18N_KEYS,
} from 'dashboard/helper/catalog/constants';

const props = defineProps({
  type: { type: String, default: PRODUCT_TYPES.PRODUCT },
});

const { t } = useI18n();

const label = computed(() =>
  t(
    PRODUCT_TYPE_I18N_KEYS[props.type] ||
      PRODUCT_TYPE_I18N_KEYS[PRODUCT_TYPES.PRODUCT]
  )
);
const color = computed(() => PRODUCT_TYPE_COLORS[props.type] || 'slate');
</script>

<template>
  <WootLabel compact :label="label" :color="color" />
</template>
