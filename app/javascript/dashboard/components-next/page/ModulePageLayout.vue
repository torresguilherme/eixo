<script setup>
// The one page frame of the EIXO modules (CRM, propostas, Pix, financeiro,
// catálogo, rastreamento, consultas): a 56px header with the title, an
// optional line of context and the page actions, then the content, which
// scrolls on its own. See DESIGN.md, "Anatomia da página".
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
      class="flex flex-wrap items-center justify-between min-h-14 px-4 py-2.5 border-b gap-x-6 gap-y-2 sm:px-6 border-n-weak"
    >
      <div class="min-w-0">
        <h1
          class="mb-0 text-base font-semibold leading-6 truncate text-n-slate-12"
        >
          {{ title }}
        </h1>
        <p
          v-if="subtitle"
          class="mb-0 text-sm leading-5 truncate text-n-slate-11"
        >
          {{ subtitle }}
        </p>
      </div>
      <div class="flex flex-wrap items-center gap-2">
        <slot name="actions" />
      </div>
    </header>
    <div class="flex-1 min-h-0 pb-16 overflow-auto md:pb-0">
      <slot />
    </div>
  </section>
</template>
