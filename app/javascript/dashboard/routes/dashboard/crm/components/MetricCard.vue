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
    class="flex flex-col gap-1 border rounded-xl border-n-weak bg-n-solid-1"
    :class="size === 'lg' ? 'p-5' : 'p-4'"
  >
    <span class="flex items-center gap-2 text-xs truncate text-n-slate-11">
      <span
        v-if="icon"
        class="flex items-center justify-center rounded-md size-6 shrink-0"
        :class="{
          'bg-n-alpha-2 text-n-slate-11': tone === 'default',
          'bg-n-teal-3 text-n-teal-11': tone === 'positive',
          'bg-n-ruby-3 text-n-ruby-11': tone === 'negative',
        }"
      >
        <span :class="icon" class="size-3.5" />
      </span>
      {{ label }}
    </span>
    <span
      class="font-semibold truncate"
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
