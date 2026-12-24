<script setup>
import { useI18n } from 'vue-i18n';
import QuoteBreakdown from 'dashboard/routes/dashboard/catalog/components/QuoteBreakdown.vue';

// What EIXO worked out for one answer (AiAgents::Commerce::Evidence), as the simulator shows it.
defineProps({ calculations: { type: Array, default: () => [] } });

const { t } = useI18n();
</script>

<template>
  <div v-if="calculations.length" class="grid min-w-0 gap-3 py-2">
    <p class="m-0 text-xs font-medium text-n-slate-12">
      {{ t('AI_AGENT.CALCULATIONS.TITLE') }}
    </p>
    <QuoteBreakdown
      v-for="(calculation, index) in calculations"
      :key="index"
      :quote="calculation"
      compact
    />
  </div>
</template>
