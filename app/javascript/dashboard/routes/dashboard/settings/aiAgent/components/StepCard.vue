<script setup>
defineProps({
  number: { type: Number, required: true },
  title: { type: String, required: true },
  description: { type: String, default: '' },
  done: { type: Boolean, default: false },
});
</script>

<template>
  <section
    class="flex gap-4 p-5 rounded-xl outline outline-1 outline-n-weak bg-n-solid-1"
  >
    <span
      class="flex items-center justify-center flex-shrink-0 text-sm font-semibold rounded-full size-8"
      :class="done ? 'bg-n-teal-9 text-white' : 'bg-n-alpha-2 text-n-slate-12'"
    >
      <span v-if="done" class="i-lucide-check size-4" />
      <template v-else>{{ number }}</template>
    </span>
    <div class="flex flex-col flex-1 min-w-0 gap-4">
      <header class="flex flex-col gap-1">
        <h3 class="text-base font-semibold text-n-slate-12">{{ title }}</h3>
        <p v-if="description" class="text-sm text-n-slate-11">
          {{ description }}
        </p>
      </header>
      <slot />
    </div>
  </section>
</template>
