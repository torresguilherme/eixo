<script setup>
import { useI18n } from 'vue-i18n';
import { TEMPLATES } from '../aiAgentDefaults';

defineProps({
  current: { type: String, default: '' },
});
const emit = defineEmits(['apply']);
const { t } = useI18n();
</script>

<template>
  <div class="flex flex-col gap-2">
    <div class="flex flex-col gap-0.5">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('AI_AGENT.TEMPLATES.TITLE') }}
      </span>
      <span class="text-xs text-n-slate-11">
        {{ t('AI_AGENT.TEMPLATES.HELP') }}
      </span>
    </div>
    <div class="grid gap-2 grid-cols-2 sm:grid-cols-4">
      <button
        v-for="template in TEMPLATES"
        :key="template.key"
        type="button"
        data-test="ai-agent-template"
        class="flex flex-col items-start gap-1.5 p-3 text-left rounded-lg outline outline-1 -outline-offset-1 transition-colors"
        :class="
          template.key === current
            ? 'outline-n-brand bg-n-brand/5'
            : 'outline-n-weak hover:bg-n-alpha-1'
        "
        @click="emit('apply', template)"
      >
        <span
          :class="template.icon"
          class="size-[18px] text-n-slate-11"
          aria-hidden="true"
        />
        <span class="text-sm font-medium leading-tight text-n-slate-12">
          {{ t(`AI_AGENT.TEMPLATES.${template.key}.NAME`) }}
        </span>
        <span class="text-[11px] leading-snug text-n-slate-10 line-clamp-2">
          {{
            template.key === current
              ? t('AI_AGENT.TEMPLATES.CURRENT')
              : t(`AI_AGENT.TEMPLATES.${template.key}.HINT`)
          }}
        </span>
      </button>
    </div>
  </div>
</template>
