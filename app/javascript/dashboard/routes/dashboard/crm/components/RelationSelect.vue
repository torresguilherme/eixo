<script setup>
import { ref, computed, onMounted } from 'vue';
import { useI18n } from 'vue-i18n';
import ComboBox from 'dashboard/components-next/combobox/ComboBox.vue';
import { useCrmRelationOptions } from 'dashboard/composables/crm/useCrmRelationOptions';
import { CRM_UNASSIGNED } from 'dashboard/helper/crm/constants';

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
  includeUnassigned: { type: Boolean, default: false },
});

const emit = defineEmits(['update:modelValue', 'update:label']);

const { uiFlags, loadOptions } = useCrmRelationOptions();

const { t } = useI18n();
const matches = ref([]);
const selectedOption = ref(null);

const isLoading = computed(() => uiFlags.value[props.kind]);

const options = computed(() =>
  props.includeUnassigned
    ? [
        { value: CRM_UNASSIGNED, label: t('CRM.COMMON.UNASSIGNED') },
        ...matches.value,
      ]
    : matches.value
);

const displayLabel = computed(() =>
  selectedOption.value?.value === props.modelValue
    ? selectedOption.value.label
    : props.label
);

const fetchOptions = async (query = '') => {
  matches.value = await loadOptions(props.kind, query);
};

const handleSearch = query => fetchOptions(query);

const handleSelect = value => {
  selectedOption.value = options.value.find(item => item.value === value);
  emit('update:modelValue', value);
  emit('update:label', selectedOption.value?.label || '');
};

onMounted(() => fetchOptions());
</script>

<template>
  <ComboBox
    :options="options"
    :model-value="modelValue"
    :placeholder="placeholder"
    :display-label="displayLabel"
    :loading="isLoading"
    :disabled="disabled"
    use-api-results
    @search="handleSearch"
    @update:model-value="handleSelect"
  />
</template>
