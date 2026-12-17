<script setup>
import Icon from 'dashboard/components-next/icon/Icon.vue';

// One cell of the stats strip on the home page. The number only takes a
// color when it asks for attention (amber, ruby); otherwise it stays neutral.
defineProps({
  label: { type: String, required: true },
  value: { type: [String, Number], default: '—' },
  helper: { type: String, default: '' },
  icon: { type: String, required: true },
  to: { type: Object, default: null },
  tone: {
    type: String,
    default: 'blue',
    validator: value => ['blue', 'teal', 'amber', 'ruby'].includes(value),
  },
});

const VALUE_TONES = {
  amber: 'text-n-amber-11',
  ruby: 'text-n-ruby-11',
};
</script>

<template>
  <component
    :is="to ? 'router-link' : 'div'"
    :to="to"
    class="flex flex-col min-w-0 gap-0.5 px-4 py-3 transition-colors"
    :class="to ? 'hover:bg-n-alpha-1 focus-visible:bg-n-alpha-1' : ''"
  >
    <span class="flex items-center gap-1.5 text-xs truncate text-n-slate-11">
      <Icon :icon="icon" class="size-3.5 shrink-0" />
      {{ label }}
    </span>
    <span
      class="text-xl font-semibold leading-7 tabular-nums"
      :class="VALUE_TONES[tone] || 'text-n-slate-12'"
    >
      {{ value }}
    </span>
    <span
      v-if="helper"
      class="text-xs truncate"
      :class="tone === 'ruby' ? 'text-n-ruby-11' : 'text-n-slate-10'"
    >
      {{ helper }}
    </span>
  </component>
</template>
