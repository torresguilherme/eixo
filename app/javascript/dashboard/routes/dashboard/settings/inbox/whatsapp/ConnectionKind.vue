<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Label from 'dashboard/components-next/label/Label.vue';

const props = defineProps({
  // official | official_partner | unofficial, as the server classifies the connection.
  kind: { type: String, required: true },
});

const { t } = useI18n();

const label = computed(
  () =>
    ({
      official: t('WHATSAPP_CONNECTION.KIND.OFFICIAL'),
      official_partner: t('WHATSAPP_CONNECTION.KIND.OFFICIAL_PARTNER'),
      unofficial: t('WHATSAPP_CONNECTION.KIND.UNOFFICIAL'),
    })[props.kind]
);
</script>

<template>
  <Label
    v-if="label"
    compact
    :label="label"
    :color="kind === 'unofficial' ? 'amber' : 'slate'"
  />
</template>
