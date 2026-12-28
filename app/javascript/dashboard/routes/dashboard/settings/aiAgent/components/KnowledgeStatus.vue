<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Icon from 'dashboard/components-next/icon/Icon.vue';

const props = defineProps({
  status: { type: String, required: true },
  failureReason: { type: String, default: '' },
  conflicts: { type: Number, default: 0 },
});

const { t } = useI18n();

const ERROR_CODES = [
  'unknown_type',
  'pdf_disabled',
  'too_large',
  'too_many_entries',
  'too_large_uncompressed',
  'corrupt_archive',
  'corrupt_file',
  'macro',
  'legacy_office',
  'scanned_pdf',
  'encrypted_pdf',
  'no_text',
  'no_records',
  'internal_error',
];

// The stored failure code, explained. Empty when there is nothing to explain.
const failureText = computed(() =>
  ERROR_CODES.includes(props.failureReason)
    ? t(`AI_AGENT.KNOWLEDGE.FAILURE.${props.failureReason}`)
    : ''
);

// Each state has a dot colour, a label and its own explanation, so a failure or
// a conflict never shows up as a silent grey pill.
const STATES = {
  available: {
    label: 'AVAILABLE',
    tone: 'teal',
    icon: 'i-lucide-circle-check',
  },
  waiting: { label: 'WAITING', tone: 'slate', icon: 'i-lucide-clock' },
  processing: { label: 'PROCESSING', tone: 'blue', icon: 'i-lucide-loader' },
  conflict: {
    label: 'CONFLICT',
    tone: 'amber',
    icon: 'i-lucide-alert-triangle',
  },
  failed: { label: 'FAILED', tone: 'ruby', icon: 'i-lucide-circle-alert' },
  expired: { label: 'EXPIRED', tone: 'amber', icon: 'i-lucide-calendar-x' },
  disabled: { label: 'DISABLED', tone: 'slate', icon: 'i-lucide-circle-off' },
  left_out: { label: 'LEFT_OUT', tone: 'amber', icon: 'i-lucide-circle-minus' },
  discarded: { label: 'DISCARDED', tone: 'slate', icon: 'i-lucide-circle-off' },
};

const TONES = {
  teal: 'text-n-teal-11 bg-n-teal-2',
  blue: 'text-n-blue-11 bg-n-blue-2',
  amber: 'text-n-amber-11 bg-n-amber-2',
  ruby: 'text-n-ruby-11 bg-n-ruby-2',
  slate: 'text-n-slate-11 bg-n-alpha-2',
};

const key = computed(() => (props.conflicts ? 'conflict' : props.status));
const state = computed(() => STATES[key.value] || STATES.waiting);
const classes = computed(() => TONES[state.value.tone]);
</script>

<template>
  <span class="inline-flex flex-col items-start gap-1">
    <span
      class="inline-flex items-center gap-1.5 px-2 py-0.5 text-xs font-medium rounded-md whitespace-nowrap"
      :class="classes"
    >
      <Icon :icon="state.icon" class="size-3.5 shrink-0" />
      {{ t(`AI_AGENT.CENTRAL.KNOWLEDGE.STATES.${state.label}`) }}
    </span>
    <span v-if="failureText" class="max-w-56 text-xs text-n-slate-11">
      {{ failureText }}
    </span>
  </span>
</template>
