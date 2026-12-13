<script setup>
import Icon from 'dashboard/components-next/icon/Icon.vue';

defineProps({
  label: { type: String, required: true },
  value: { type: [String, Number], default: '—' },
  helper: { type: String, default: '' },
  icon: { type: String, required: true },
  to: { type: Object, default: null },
  // Color of the icon badge, and of the helper line for "attention".
  tone: {
    type: String,
    default: 'blue',
    validator: value => ['blue', 'teal', 'amber', 'ruby'].includes(value),
  },
});

const TONES = {
  blue: 'bg-n-blue-3 text-n-blue-11',
  teal: 'bg-n-teal-3 text-n-teal-11',
  amber: 'bg-n-amber-3 text-n-amber-11',
  ruby: 'bg-n-ruby-3 text-n-ruby-11',
};
</script>

<template>
  <component
    :is="to ? 'router-link' : 'div'"
    :to="to"
    class="flex items-start gap-3 p-4 transition-colors border group rounded-2xl border-n-weak bg-n-solid-1"
    :class="to ? 'hover:border-n-strong hover:bg-n-alpha-1' : ''"
  >
    <span
      class="flex items-center justify-center shrink-0 size-10 rounded-xl"
      :class="TONES[tone]"
    >
      <Icon :icon="icon" class="size-5" />
    </span>
    <span class="flex flex-col min-w-0">
      <span class="text-xs truncate text-n-slate-11">{{ label }}</span>
      <span class="text-2xl font-semibold leading-tight text-n-slate-12">
        {{ value }}
      </span>
      <span
        v-if="helper"
        class="text-xs truncate"
        :class="tone === 'ruby' ? 'text-n-ruby-11' : 'text-n-slate-10'"
      >
        {{ helper }}
      </span>
    </span>
  </component>
</template>
