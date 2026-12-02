<script setup>
defineProps({
  overline: { type: String, default: '' },
  title: { type: String, required: true },
  subtitle: { type: String, default: '' },
});
</script>

<template>
  <section
    class="flex flex-col w-full h-full min-h-0 overflow-hidden bg-n-surface-1"
  >
    <header
      class="flex flex-wrap items-center justify-between gap-3 px-6 py-4 border-b border-n-weak"
    >
      <div class="min-w-0">
        <span
          v-if="overline"
          class="block mb-1 text-xs font-medium tracking-wide uppercase text-n-slate-10"
        >
          {{ overline }}
        </span>
        <h1 class="mb-0 text-lg font-medium truncate text-n-slate-12">
          {{ title }}
        </h1>
        <p v-if="subtitle" class="mb-0 text-sm truncate text-n-slate-11">
          {{ subtitle }}
        </p>
      </div>
      <div class="flex items-center gap-2">
        <slot name="actions" />
      </div>
    </header>
    <div class="flex-1 min-h-0 overflow-auto">
      <slot />
    </div>
  </section>
</template>
