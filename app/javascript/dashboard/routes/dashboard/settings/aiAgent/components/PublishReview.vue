<script setup>
import { useI18n } from 'vue-i18n';
import Input from 'dashboard/components-next/input/Input.vue';

defineProps({
  changes: { type: Array, default: () => [] },
  // Hides the note field when reviewing an old version, where a note makes no
  // sense.
  noteHidden: { type: Boolean, default: false },
});
const note = defineModel('note', { type: String, default: '' });
const { t, te } = useI18n();

const columnLabels = {
  name: () => t('AI_AGENT.CENTRAL.FIELDS.name'),
  enabled: () => t('AI_AGENT.CENTRAL.FIELDS.enabled'),
  business_description: () => t('AI_AGENT.CENTRAL.FIELDS.business_description'),
  instructions: () => t('AI_AGENT.CENTRAL.FIELDS.instructions'),
  handoff_message: () => t('AI_AGENT.CENTRAL.FIELDS.handoff_message'),
  schedule: () => t('AI_AGENT.CENTRAL.FIELDS.schedule'),
  use_catalog: () => t('AI_AGENT.CENTRAL.FIELDS.use_catalog'),
  knowledge: () => t('AI_AGENT.CENTRAL.TABS.KNOWLEDGE'),
};

// settings.tone -> AI_AGENT.CENTRAL.FIELDS.SETTINGS_TONE, channels.<inbox>.handoff_message -> ...
const fieldLabel = field => {
  const [scope, ...rest] = field.split('.');
  if (scope === 'settings') {
    return t(
      `AI_AGENT.CENTRAL.FIELDS.SETTINGS_${rest.join('_').toUpperCase()}`
    );
  }
  if (scope === 'channels') {
    const key = rest[rest.length - 1].toUpperCase();
    return t('AI_AGENT.CENTRAL.FIELDS.CHANNEL', {
      field: t(`AI_AGENT.CENTRAL.FIELDS.CHANNEL_${key}`),
    });
  }
  return columnLabels[field]?.() || field;
};

const FAQ_FIELD = 'settings.faq';

// Saved choices are codes ("friendly"); the owner reads the label of the screen.
const CHOICES = {
  tone: code => `AI_AGENT.STYLE.TONES.${code}.LABEL`,
  reply_length: code => `AI_AGENT.STYLE.LENGTHS.${code}`,
  emoji_mode: code => `AI_AGENT.STYLE.EMOJI_MODES.${code}`,
  name_timing: code => `AI_AGENT.STYLE.NAME_TIMINGS.${code}`,
  rules: code => `AI_AGENT.RULES.ITEMS.${code}`,
};
const choice = (code, field) => {
  const key = CHOICES[field.split('.').pop()]?.(code);
  return key && te(key) ? t(key) : String(code);
};

const RESUME_FIELD = 'settings.resume_after_close';

const display = (value, field) => {
  // Kept only when on, so an absent value is a "no".
  if (field === RESUME_FIELD)
    return t(`AI_AGENT.OPERATION.${value ? 'YES' : 'NO'}`);
  if (value === null || value === undefined || value === '') {
    return t('AI_AGENT.CENTRAL.FIELDS.EMPTY');
  }
  if (Array.isArray(value)) {
    if (field === FAQ_FIELD)
      return value.map(item => `${item.question}\n${item.answer}`).join('\n\n');
    return value.map(item => choice(item, field)).join('\n');
  }
  if (typeof value === 'object') return JSON.stringify(value);
  if (typeof value === 'boolean')
    return t(`AI_AGENT.OPERATION.${value ? 'YES' : 'NO'}`);
  return choice(value, field);
};
</script>

<template>
  <div class="flex flex-col gap-4">
    <ul
      v-if="changes.length"
      class="flex flex-col m-0 list-none divide-y rounded-lg outline outline-1 -outline-offset-1 outline-n-weak divide-n-weak"
    >
      <li
        v-for="change in changes"
        :key="change.field"
        class="grid gap-2 px-3 py-2 text-sm sm:grid-cols-[minmax(0,10rem)_minmax(0,1fr)]"
      >
        <span class="text-n-slate-11 break-words">
          {{ fieldLabel(change.field) }}
        </span>
        <span
          class="flex flex-wrap gap-1.5 min-w-0"
          :class="
            change.field === FAQ_FIELD ? 'flex-col items-start' : 'items-center'
          "
        >
          <span
            v-if="change.before !== null || change.field === RESUME_FIELD"
            class="max-w-full whitespace-pre-wrap break-words px-1.5 py-0.5 text-xs rounded bg-n-alpha-1 text-n-slate-11 line-through"
          >
            {{ display(change.before, change.field) }}
          </span>
          <span class="i-lucide-arrow-right size-3 text-n-slate-10 shrink-0" />
          <span
            class="max-w-full whitespace-pre-wrap break-words text-n-slate-12"
          >
            {{ display(change.after, change.field) }}
          </span>
        </span>
      </li>
    </ul>

    <Input
      v-if="!noteHidden"
      v-model="note"
      :label="t('AI_AGENT.CENTRAL.PUBLISH.NOTE_LABEL')"
      :placeholder="t('AI_AGENT.CENTRAL.PUBLISH.NOTE_PLACEHOLDER')"
      :maxlength="500"
    />
  </div>
</template>
