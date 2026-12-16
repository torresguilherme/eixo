<script setup>
defineProps({
  title: { type: String, required: true },
  subtitle: { type: String, default: '' },
  // Lucide class shown in a brand-tinted tile next to the title.
  icon: { type: String, default: '' },
});
</script>

<template>
  <section
    class="flex flex-col w-full h-full min-h-0 overflow-hidden bg-n-surface-1"
  >
    <header
      class="flex flex-wrap items-center justify-between px-4 py-3.5 border-b gap-x-6 gap-y-3 sm:px-6 border-n-weak"
    >
      <div class="flex items-center min-w-0 gap-3">
        <span
          v-if="icon"
          class="flex items-center justify-center rounded-lg size-8 shrink-0 text-n-brand bg-gradient-to-b from-n-brand/15 to-n-brand/5 outline outline-1 -outline-offset-1 outline-n-brand/20"
          aria-hidden="true"
        >
          <span :class="icon" class="size-4" />
        </span>
        <div class="min-w-0">
          <h1
            class="mb-0 text-lg font-semibold leading-tight tracking-tight break-words text-n-slate-12"
          >
            {{ title }}
          </h1>
          <p
            v-if="subtitle"
            class="mt-0.5 mb-0 text-[13px] leading-snug text-n-slate-11"
          >
            {{ subtitle }}
          </p>
        </div>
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
