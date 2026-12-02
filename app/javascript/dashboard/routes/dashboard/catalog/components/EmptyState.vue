<script setup>
defineProps({
  title: { type: String, required: true },
  subtitle: { type: String, default: '' },
});
</script>

<template>
  <div
    class="flex flex-col items-center justify-center gap-2 py-10 text-center"
  >
    <p class="mb-0 text-sm font-medium text-n-slate-12">{{ title }}</p>
    <p v-if="subtitle" class="mb-0 text-sm text-n-slate-11">
      {{ subtitle }}
    </p>
    <slot name="actions" />
  </div>
</template>
