<script setup>
defineProps({
  label: { type: String, required: true },
  value: { type: String, required: true },
  helper: { type: String, default: '' },
  tone: {
    type: String,
    default: 'default',
    validator: value => ['default', 'positive', 'negative'].includes(value),
  },
});
</script>

<template>
  <div
    class="flex flex-col gap-1 p-4 border rounded-xl border-n-weak bg-n-solid-1"
  >
    <span class="text-xs truncate text-n-slate-11">{{ label }}</span>
    <span
      class="text-xl font-medium truncate"
      :class="{
        'text-n-slate-12': tone === 'default',
        'text-n-teal-11': tone === 'positive',
        'text-n-ruby-11': tone === 'negative',
      }"
    >
      {{ value }}
    </span>
    <span v-if="helper" class="text-xs truncate text-n-slate-10">
      {{ helper }}
    </span>
  </div>
</template>
