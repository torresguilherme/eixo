<script setup>
defineProps({
  label: { type: String, required: true },
  value: { type: String, required: true },
  helper: { type: String, default: '' },
  icon: { type: String, default: '' },
  size: {
    type: String,
    default: 'md',
    validator: value => ['md', 'lg'].includes(value),
  },
  tone: {
    type: String,
    default: 'default',
    validator: value => ['default', 'positive', 'negative'].includes(value),
  },
});
</script>

<template>
  <div
    class="flex flex-col gap-1.5 border rounded-xl border-n-weak bg-n-solid-1 shadow-[0_1px_2px_rgba(0,0,0,0.04)] transition-shadow hover:shadow-[0_4px_12px_-6px_rgba(0,0,0,0.12)]"
    :class="size === 'lg' ? 'p-5' : 'p-4'"
  >
    <span class="flex items-center gap-2 text-xs truncate text-n-slate-11">
      <span
        v-if="icon"
        class="flex items-center justify-center rounded-md size-6 shrink-0"
        :class="{
          'bg-n-brand/10 text-n-brand': tone === 'default',
          'bg-n-teal-3 text-n-teal-11': tone === 'positive',
          'bg-n-ruby-3 text-n-ruby-11': tone === 'negative',
        }"
      >
        <span :class="icon" class="size-3.5" />
      </span>
      {{ label }}
    </span>
    <span
      class="font-semibold tracking-tight truncate tabular-nums"
      :class="[
        size === 'lg' ? 'text-2xl' : 'text-xl',
        {
          'text-n-slate-12': tone === 'default',
          'text-n-teal-11': tone === 'positive',
          'text-n-ruby-11': tone === 'negative',
        },
      ]"
    >
      {{ value }}
    </span>
    <span v-if="helper" class="text-xs truncate text-n-slate-10">
      {{ helper }}
    </span>
  </div>
</template>
