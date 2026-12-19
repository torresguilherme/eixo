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
const { t } = useI18n();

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
  return t(`AI_AGENT.CENTRAL.FIELDS.${field.toUpperCase()}`);
};

const FAQ_FIELD = 'settings.faq';

const display = (value, field) => {
  if (value === null || value === undefined || value === '') {
    return t('AI_AGENT.CENTRAL.FIELDS.EMPTY');
  }
  if (Array.isArray(value)) {
    if (field === FAQ_FIELD)
      return value.map(item => `${item.question}\n${item.answer}`).join('\n\n');
    return value.join(', ');
  }
  if (typeof value === 'object') return JSON.stringify(value);
  return String(value);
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
        class="grid gap-2 px-3 py-2 text-sm"
        :class="
          change.field === FAQ_FIELD
            ? 'grid-cols-1 sm:grid-cols-[minmax(0,10rem)_1fr]'
            : 'grid-cols-[minmax(0,10rem)_1fr]'
        "
      >
        <span
          class="text-n-slate-11 truncate"
          :title="fieldLabel(change.field)"
        >
          {{ fieldLabel(change.field) }}
        </span>
        <span
          class="flex flex-wrap gap-1.5 min-w-0"
          :class="
            change.field === FAQ_FIELD ? 'flex-col items-start' : 'items-center'
          "
        >
          <span
            v-if="change.before !== null"
            class="px-1.5 py-0.5 text-xs rounded bg-n-alpha-1 text-n-slate-10 line-through"
            :class="
              change.field === FAQ_FIELD
                ? 'max-w-full whitespace-pre-wrap break-words'
                : 'truncate max-w-[14rem]'
            "
          >
            {{ display(change.before, change.field) }}
          </span>
          <span class="i-lucide-arrow-right size-3 text-n-slate-10 shrink-0" />
          <span
            class="text-n-slate-12"
            :class="
              change.field === FAQ_FIELD
                ? 'max-w-full whitespace-pre-wrap break-words'
                : 'truncate max-w-[16rem]'
            "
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
