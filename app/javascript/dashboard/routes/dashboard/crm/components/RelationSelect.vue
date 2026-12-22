<script setup>
import { ref, computed, onMounted } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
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
  // Offers to create the typed contact or company when nothing matches it.
  creatable: { type: Boolean, default: false },
});

const emit = defineEmits(['update:modelValue', 'update:label', 'pending']);

const CREATE_VALUE = '__create__';

const { uiFlags, loadOptions, createOption } = useCrmRelationOptions();

const { t } = useI18n();
const matches = ref([]);
const query = ref('');
const selectedOption = ref(null);

const isLoading = computed(() => uiFlags.value[props.kind]);

const normalize = text =>
  String(text || '')
    .trim()
    .toLocaleLowerCase();

const createOptionItem = computed(() => {
  const name = query.value.trim();
  if (!props.creatable || props.kind === 'assignee' || !name) return null;
  // A contact option reads "Name (email)": compare with the name part too.
  const exists = matches.value.some(
    item =>
      normalize(item.label) === normalize(name) ||
      normalize(item.label).startsWith(`${normalize(name)} (`)
  );
  return exists
    ? null
    : { value: CREATE_VALUE, label: t('CRM.FORM.CREATE_OPTION', { name }) };
});

const options = computed(() => {
  const list = props.includeUnassigned
    ? [
        { value: CRM_UNASSIGNED, label: t('CRM.COMMON.UNASSIGNED') },
        ...matches.value,
      ]
    : [...matches.value];
  return createOptionItem.value ? [...list, createOptionItem.value] : list;
});

const displayLabel = computed(() =>
  selectedOption.value?.value === props.modelValue
    ? selectedOption.value.label
    : props.label
);

const fetchOptions = async (text = '') => {
  matches.value = await loadOptions(props.kind, text);
};

const handleSearch = text => {
  query.value = text || '';
  return fetchOptions(text);
};

// `pending` lets the form hold its save button: saving while the record is
// still being created would store the deal without it.
const createAndSelect = async () => {
  const name = query.value.trim();
  emit('pending', true);
  try {
    const option = await createOption(props.kind, name);
    matches.value = [option];
    selectedOption.value = option;
    emit('update:modelValue', option.value);
    emit('update:label', option.label);
  } catch {
    useAlert(t('CRM.FORM.CREATE_OPTION_ERROR', { name }));
  } finally {
    emit('pending', false);
  }
};

const handleSelect = value => {
  if (value === CREATE_VALUE) {
    createAndSelect();
    return;
  }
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
