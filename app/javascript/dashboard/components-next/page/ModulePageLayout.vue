<script setup>
import ModulePageHeader from './ModulePageHeader.vue';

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
    <ModulePageHeader :title="title" :subtitle="subtitle">
      <template v-if="$slots.actions" #actions>
        <slot name="actions" />
      </template>
    </ModulePageHeader>
    <div class="flex-1 min-h-0 pb-16 overflow-auto md:pb-0">
      <slot />
    </div>
  </section>
</template>
