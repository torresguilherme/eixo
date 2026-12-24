<script setup>
defineProps({
  label: { type: String, default: '' },
  name: { type: String, required: true },
  icon: { type: String, default: '' },
  hasError: { type: Boolean, default: false },
  helpMessage: { type: String, default: '' },
  errorMessage: { type: String, default: '' },
});
</script>

<template>
  <div class="flex flex-col gap-1.5">
    <div
      v-if="label || $slots.rightOfLabel"
      class="flex items-baseline justify-between gap-3"
    >
      <label
        v-if="label"
        :for="name"
        class="m-0 text-sm font-medium leading-5 text-n-slate-12"
      >
        <slot name="label">
          {{ label }}
        </slot>
      </label>
      <slot name="rightOfLabel" />
    </div>
    <div class="w-full">
      <div class="flex items-center relative w-full">
        <fluent-icon
          v-if="icon"
          size="16"
          :icon="icon"
          class="absolute left-2 transform text-n-slate-9 w-5 h-5"
        />
        <slot />
      </div>
      <p
        v-if="errorMessage && hasError"
        :id="`${name}_error`"
        class="text-sm mt-1.5 mb-0 text-n-ruby-11 leading-5"
      >
        {{ errorMessage }}
      </p>
      <div
        v-else-if="helpMessage || $slots.help"
        class="text-sm mt-1.5 text-n-slate-11 leading-5"
      >
        <slot name="help">
          {{ helpMessage }}
        </slot>
      </div>
    </div>
  </div>
</template>
