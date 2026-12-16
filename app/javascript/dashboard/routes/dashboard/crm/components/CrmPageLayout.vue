<script setup>
defineProps({
  title: { type: String, required: true },
  subtitle: { type: String, default: '' },
});
</script>

<template>
  <section
    class="flex flex-col w-full h-full min-h-0 overflow-hidden bg-n-surface-1"
  >
    <header
      class="flex flex-wrap items-center justify-between gap-x-6 gap-y-3 px-4 py-4 border-b sm:px-6 sm:py-5 border-n-weak bg-n-solid-1"
    >
      <div class="min-w-0">
        <h1
          class="mb-0 text-xl font-semibold tracking-tight break-words text-n-slate-12"
        >
          {{ title }}
        </h1>
        <p v-if="subtitle" class="mt-0.5 mb-0 text-sm text-n-slate-11">
          {{ subtitle }}
        </p>
      </div>
      <div class="flex flex-wrap items-center gap-2">
        <slot name="actions" />
      </div>
    </header>
    <div class="flex-1 min-h-0 overflow-auto">
      <slot />
    </div>
  </section>
</template>
