<script setup>
import { ref, computed, onMounted } from 'vue';
import ComboBox from 'dashboard/components-next/combobox/ComboBox.vue';
import { useCrmRelationOptions } from 'dashboard/composables/crm/useCrmRelationOptions';

const props = defineProps({
  kind: {
    type: String,
    required: true,
    validator: value => ['contact', 'company', 'assignee'].includes(value),
  },
  modelValue: { type: [Number, String], default: '' },
  label: { type: String, default: '' },
  placeholder: { type: String, default: '' },
  disabled: { type: Boolean, default: false },
});

const emit = defineEmits(['update:modelValue', 'update:label']);

const { uiFlags, loadOptions } = useCrmRelationOptions();

const options = ref([]);
const selectedLabel = ref('');

const isLoading = computed(() => uiFlags.value[props.kind]);

const fetchOptions = async (query = '') => {
  options.value = await loadOptions(props.kind, query);
};

const handleSearch = query => fetchOptions(query);

const handleSelect = value => {
  const option = options.value.find(item => item.value === value);
  selectedLabel.value = option?.label || '';
  emit('update:modelValue', value);
  emit('update:label', selectedLabel.value);
};

onMounted(() => fetchOptions());
</script>

<template>
  <ComboBox
    :options="options"
    :model-value="modelValue"
    :placeholder="placeholder"
    :display-label="selectedLabel || label"
    :loading="isLoading"
    :disabled="disabled"
    :use-api-results="true"
    @search="handleSearch"
    @update:model-value="handleSelect"
  />
</template>
