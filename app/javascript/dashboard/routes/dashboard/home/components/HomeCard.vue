<script setup>
import Icon from 'dashboard/components-next/icon/Icon.vue';

defineProps({
  title: { type: String, required: true },
  icon: { type: String, default: '' },
  actionLabel: { type: String, default: '' },
  actionTo: { type: Object, default: null },
});
</script>

<template>
  <section
    class="flex flex-col min-w-0 overflow-hidden border rounded-lg border-n-weak bg-n-solid-1"
  >
    <header class="flex items-center justify-between gap-3 px-4 pt-3.5 pb-2.5">
      <div class="flex items-center min-w-0 gap-2">
        <Icon
          v-if="icon"
          :icon="icon"
          class="size-4 shrink-0 text-n-slate-11"
        />
        <h2 class="mb-0 text-sm font-semibold truncate text-n-slate-12">
          {{ title }}
        </h2>
      </div>
      <router-link
        v-if="actionLabel && actionTo"
        :to="actionTo"
        class="inline-flex items-center gap-1 text-xs font-medium shrink-0 text-n-slate-11 hover:text-n-slate-12"
      >
        {{ actionLabel }}
        <Icon icon="i-lucide-arrow-right" class="size-3" />
      </router-link>
    </header>
    <div class="flex flex-col flex-1 min-h-0 px-4 pb-4">
      <slot />
    </div>
  </section>
</template>
