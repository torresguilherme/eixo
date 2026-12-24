<script setup>
import { nextTick, ref } from 'vue';
import Select from 'dashboard/components-next/select/Select.vue';

// The select of the app with its label, and the reason of an error in words and not only in
// colour. The name is given apart because a label around a select would read its options too.
const props = defineProps({
  label: { type: String, default: '' },
  ariaLabel: { type: String, default: '' },
  error: { type: String, default: '' },
  // Each choice is added to a list and the field goes back to its invitation, keeping the focus.
  adds: { type: Boolean, default: false },
});
const emit = defineEmits(['add']);
defineOptions({ inheritAttrs: false });
const model = defineModel({ type: [String, Number, Boolean], default: '' });
const root = ref(null);

const choose = async value => {
  if (!props.adds) {
    model.value = value;
    return;
  }
  if (value !== '') emit('add', value);
  await nextTick();
  const select = root.value?.querySelector('select');
  if (select) select.value = '';
};
</script>

<template>
  <component
    :is="label ? 'label' : 'div'"
    ref="root"
    class="grid min-w-0 gap-1.5"
  >
    <span v-if="label" class="text-sm font-medium text-n-slate-12">
      {{ label }}
    </span>
    <Select
      v-bind="$attrs"
      :model-value="adds ? '' : model"
      :aria-label="ariaLabel || label"
      :error="error"
      class="w-full"
      @update:model-value="choose"
    />
    <span v-if="error" class="text-sm text-n-ruby-11">{{ error }}</span>
  </component>
</template>
