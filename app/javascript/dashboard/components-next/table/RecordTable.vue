<script setup>
defineProps({
  label: { type: String, required: true },
});
</script>

<template>
  <div
    role="region"
    tabindex="0"
    :aria-label="label"
    class="min-w-0 overflow-auto focus-visible:outline focus-visible:outline-2 focus-visible:-outline-offset-2 focus-visible:outline-n-brand"
  >
    <table
      class="w-full text-sm border-separate border-spacing-0 [&_thead]:sticky [&_thead]:top-0 [&_thead]:z-[1] [&_thead]:bg-n-surface-1 [&_th]:h-10 [&_th]:px-3 sm:[&_th]:px-4 [&_th]:text-xs [&_th]:font-medium [&_th]:text-n-slate-11 [&_td]:h-10 [&_td]:px-3 sm:[&_td]:px-4 [&_td]:py-1 [&_td]:border-t [&_td]:border-n-weak [&_tbody_tr:hover]:bg-n-alpha-1 [&_tbody_tr:focus-within]:bg-n-alpha-1"
    >
      <slot />
    </table>
  </div>
</template>
