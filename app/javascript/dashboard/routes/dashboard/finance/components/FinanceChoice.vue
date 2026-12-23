<script setup>
import { useId } from 'vue';

// Two or three options side by side, each with a line saying what it means. Native radios:
// arrows move between them and the group is read with its legend.
defineProps({
  legend: { type: String, required: true },
  options: { type: Array, required: true },
  disabled: { type: Boolean, default: false },
});

const model = defineModel({ type: String, default: '' });
const name = useId();
</script>

<template>
  <fieldset class="min-w-0 p-0 m-0 border-0" :disabled="disabled">
    <legend class="p-0 mb-1.5 text-heading-3 text-n-slate-12">
      {{ legend }}
    </legend>
    <div class="grid grid-cols-2 gap-2">
      <label
        v-for="option in options"
        :key="option.value"
        class="flex flex-col justify-center min-h-11 gap-0.5 px-3 py-2 rounded-lg cursor-pointer outline outline-1 -outline-offset-1 transition-colors duration-150 has-[:focus-visible]:outline-2 has-[:focus-visible]:outline-n-brand has-[:disabled]:cursor-not-allowed has-[:disabled]:opacity-60"
        :class="
          model === option.value
            ? 'outline-n-brand bg-n-brand/10'
            : 'outline-n-weak hover:outline-n-strong'
        "
      >
        <input
          v-model="model"
          type="radio"
          class="sr-only"
          :name="name"
          :value="option.value"
        />
        <span class="text-sm font-medium text-n-slate-12">
          {{ option.label }}
        </span>
        <span v-if="option.hint" class="text-xs text-n-slate-11">
          {{ option.hint }}
        </span>
      </label>
    </div>
  </fieldset>
</template>
