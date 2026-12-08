<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import {
  AI_SCORE_BAND_I18N_KEYS,
  AI_SCORE_BAND_COLORS,
} from 'dashboard/helper/crm/constants';

// Shows the AI lead score for a deal: the numeric score plus its qualitative band. The
// backend writes these fields; when they are absent (scoring off or not run yet) the badge
// renders nothing so the card and header stay clean.
const props = defineProps({
  score: { type: Number, default: null },
  band: { type: String, default: null },
  summary: { type: String, default: '' },
});

const { t } = useI18n();

const hasScore = computed(
  () => props.score !== null && props.score !== undefined
);

const label = computed(() => {
  if (!hasScore.value) return '';
  const bandLabel = props.band
    ? t(AI_SCORE_BAND_I18N_KEYS[props.band] || AI_SCORE_BAND_I18N_KEYS.cold)
    : '';
  return `${props.score}${bandLabel ? ` · ${bandLabel}` : ''}`;
});

const color = computed(() => AI_SCORE_BAND_COLORS[props.band] || 'slate');
</script>

<template>
  <WootLabel
    v-if="hasScore"
    compact
    :label="label"
    :color="color"
    :description="summary"
  >
    <template #icon>
      <i class="i-lucide-sparkles size-3" />
    </template>
  </WootLabel>
  <span v-else />
</template>
