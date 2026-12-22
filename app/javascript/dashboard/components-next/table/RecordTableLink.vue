<script setup>
defineProps({
  to: { type: Object, required: true },
});
</script>

<template>
  <RouterLink
    :to="to"
    class="inline-flex items-center min-h-8 rounded-sm font-medium text-n-slate-12 hover:underline focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-n-brand [@media(pointer:coarse)]:min-h-11"
    @click.stop
  >
    <span class="min-w-0 break-words"><slot /></span>
  </RouterLink>
</template>
