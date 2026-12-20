<script setup>
defineProps({
  title: { type: String, required: true },
  subtitle: { type: String, default: '' },
});
</script>

<template>
  <header
    class="flex flex-wrap items-center justify-between shrink-0 min-h-14 px-4 py-2.5 border-b gap-x-6 gap-y-2 sm:px-6 border-n-weak bg-n-surface-1"
  >
    <div class="min-w-0 max-w-full">
      <h1
        class="mb-0 text-base font-semibold leading-6 break-words text-n-slate-12"
      >
        {{ title }}
      </h1>
      <p
        v-if="subtitle"
        class="mb-0 text-sm leading-5 break-words text-n-slate-11"
      >
        {{ subtitle }}
      </p>
    </div>
    <div v-if="$slots.actions" class="flex flex-wrap items-center gap-2">
      <slot name="actions" />
    </div>
  </header>
</template>
