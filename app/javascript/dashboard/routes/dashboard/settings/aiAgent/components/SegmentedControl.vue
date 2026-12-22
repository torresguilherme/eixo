<script setup>
defineProps({
  label: { type: String, required: true },
  options: { type: Array, required: true },
  optionLabel: { type: Function, required: true },
  help: { type: String, default: '' },
  // Draw attention to the current value (e.g. "never use emojis").
  emphasis: { type: Boolean, default: false },
});
const model = defineModel({ type: String, required: true });
</script>

<template>
  <div class="flex flex-col gap-2">
    <span class="text-sm font-medium text-n-slate-12">{{ label }}</span>
    <div
      class="inline-flex self-start p-0.5 rounded-lg bg-n-alpha-2"
      role="radiogroup"
      :aria-label="label"
    >
      <button
        v-for="option in options"
        :key="option"
        type="button"
        role="radio"
        :aria-checked="model === option"
        class="px-3 py-1 text-sm rounded-md transition-colors"
        :class="
          model === option
            ? 'bg-n-solid-1 text-n-slate-12 font-medium shadow-[0_1px_2px_rgba(0,0,0,0.08)]'
            : 'text-n-slate-11 hover:text-n-slate-12'
        "
        @click="model = option"
      >
        {{ optionLabel(option) }}
      </button>
    </div>
    <span
      v-if="help"
      class="text-xs"
      :class="emphasis ? 'text-n-slate-12 font-medium' : 'text-n-slate-11'"
    >
      {{ help }}
    </span>
  </div>
</template>
