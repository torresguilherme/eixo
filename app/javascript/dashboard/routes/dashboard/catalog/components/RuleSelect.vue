<script setup>
import Select from 'dashboard/components-next/select/Select.vue';

// The select of the app with its label, and the reason of an error in words and not only in
// colour. The name is given apart because a label around a select would read its options too.
defineProps({
  label: { type: String, default: '' },
  ariaLabel: { type: String, default: '' },
  error: { type: String, default: '' },
});
defineOptions({ inheritAttrs: false });
const model = defineModel({ type: [String, Number, Boolean], default: '' });
</script>

<template>
  <component :is="label ? 'label' : 'div'" class="grid min-w-0 gap-1.5">
    <span v-if="label" class="text-sm font-medium text-n-slate-12">
      {{ label }}
    </span>
    <Select
      v-bind="$attrs"
      v-model="model"
      :aria-label="ariaLabel || label"
      :error="error"
      class="w-full"
    />
    <span v-if="error" class="text-sm text-n-ruby-11">{{ error }}</span>
  </component>
</template>
