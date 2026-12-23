<script setup>
import { useI18n } from 'vue-i18n';
import Checkbox from 'dashboard/components-next/checkbox/Checkbox.vue';
import { RULES } from '../aiAgentDefaults';

const rules = defineModel({ type: Array, default: () => [] });
const { t } = useI18n();

// The system enforces this one for every agent, so a switch for it would do nothing.
const choices = RULES.filter(rule => rule !== 'no_payment_confirmation');

const toggle = (rule, on) => {
  const others = rules.value.filter(key => key !== rule);
  rules.value = on ? [...others, rule] : others;
};
</script>

<template>
  <div class="flex flex-col gap-2">
    <div class="flex flex-col gap-0.5">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('AI_AGENT.RULES.TITLE') }}
      </span>
      <span class="text-xs text-n-slate-11">
        {{ t('AI_AGENT.RULES.HELP') }}
      </span>
    </div>
    <div class="grid gap-x-4 gap-y-1 sm:grid-cols-2">
      <label
        v-for="rule in choices"
        :key="rule"
        data-test="ai-agent-rule"
        class="flex items-start gap-2.5 px-2 py-1.5 -mx-2 text-sm rounded-md cursor-pointer text-n-slate-12 hover:bg-n-alpha-1"
      >
        <Checkbox
          class="mt-0.5 shrink-0"
          :model-value="rules.includes(rule)"
          @update:model-value="on => toggle(rule, on)"
        />
        {{ t(`AI_AGENT.RULES.ITEMS.${rule}`) }}
      </label>
    </div>
    <p class="mt-1 mb-0 text-xs leading-5 max-w-prose text-n-slate-11">
      {{ t('AI_AGENT.RULES.ALWAYS') }}
    </p>
  </div>
</template>
