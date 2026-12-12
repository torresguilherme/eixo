<script setup>
defineProps({
  label: { type: String, required: true },
  hint: { type: String, default: '' },
  optional: { type: Boolean, default: false },
});
</script>

<template>
  <div class="flex flex-col gap-1.5 min-w-0">
    <span class="text-sm font-medium text-n-slate-12">
      {{ label }}
      <span v-if="optional" class="font-normal text-n-slate-10">
        {{ $t('ONBOARDING_NEXT.OPTIONAL') }}
      </span>
    </span>
    <slot />
    <p v-if="hint" class="text-xs text-n-slate-10">
      {{ hint }}
    </p>
  </div>
</template>
