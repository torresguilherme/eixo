<script>
export default {
  props: {
    label: {
      type: String,
      default: '',
    },
    bg: {
      type: String,
      default: 'bg-white dark:bg-n-solid-2',
    },
  },
};
</script>

<template>
  <div class="relative my-2 section-separator">
    <div class="absolute inset-0 flex items-center" aria-hidden="true">
      <div class="w-full border-t border-n-weak" />
    </div>
    <div v-if="label" class="relative flex justify-center text-sm">
      <span class="px-2 text-n-slate-11" :class="bg">
        {{ label }}
      </span>
    </div>
  </div>
</template>
