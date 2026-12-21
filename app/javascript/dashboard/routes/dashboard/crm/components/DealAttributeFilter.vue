<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useMapGetter } from 'dashboard/composables/store';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';

const props = defineProps({
  fieldId: { type: [String, Number], default: '' },
  value: { type: String, default: '' },
});
const emit = defineEmits(['apply']);
const { t } = useI18n();
const definitions = useMapGetter('attributes/getDealAttributes');
const dialog = ref(null);
const draftId = ref('');
const draftValue = ref('');
const field = computed(() =>
  definitions.value.find(item => item.id === draftId.value)
);
const activeField = computed(() =>
  definitions.value.find(item => item.id === Number(props.fieldId))
);
const fieldOptions = computed(() =>
  definitions.value.map(item => ({
    label: item.attributeDisplayName,
    value: item.id,
  }))
);
const choiceOptions = computed(() => {
  if (field.value?.attributeDisplayType === 'checkbox') {
    return [
      { value: 'true', label: t('CONTACTS_LAYOUT.FILTER.BLOCKED_TRUE') },
      { value: 'false', label: t('CONTACTS_LAYOUT.FILTER.BLOCKED_FALSE') },
    ];
  }
  if (['list', 'multi_list'].includes(field.value?.attributeDisplayType)) {
    return (field.value.attributeValues || []).map(value => ({
      label: value,
      value,
    }));
  }
  return null;
});

const open = () => {
  draftId.value = activeField.value?.id || '';
  draftValue.value = props.value;
  dialog.value.open();
};

const selectField = id => {
  draftId.value = id;
  draftValue.value = '';
};

const apply = () => {
  emit('apply', {
    customFieldId: draftId.value,
    customFieldValue: draftValue.value,
  });
  dialog.value.close();
};
</script>

<template>
  <div
    v-if="fieldOptions.length || fieldId"
    class="inline-flex items-center gap-1 mt-2"
  >
    <Button
      size="sm"
      variant="ghost"
      :color="fieldId ? 'blue' : 'slate'"
      icon="i-lucide-list-filter"
      :label="
        activeField?.attributeDisplayName || t('CRM.FILTERS.CUSTOM_FIELD')
      "
      @click="open"
    />
    <Button
      v-if="fieldId"
      size="sm"
      variant="ghost"
      color="slate"
      icon="i-lucide-x"
      :aria-label="t('CRM.FILTERS.CLEAR_CUSTOM_FIELD')"
      @click="emit('apply', { customFieldId: '', customFieldValue: '' })"
    />
    <Dialog
      ref="dialog"
      width="sm"
      :title="t('CRM.FILTERS.CUSTOM_FIELD')"
      :confirm-button-label="t('CONTACTS_LAYOUT.FILTER.BUTTONS.APPLY_FILTERS')"
      :disable-confirm-button="
        !field ||
        !draftValue.trim() ||
        (choiceOptions &&
          !choiceOptions.some(option => option.value === draftValue))
      "
      @confirm="apply"
    >
      <div class="flex flex-col gap-3">
        <Select
          :model-value="draftId"
          :options="fieldOptions"
          :placeholder="t('CRM.FILTERS.CUSTOM_FIELD')"
          :aria-label="t('CRM.FILTERS.CUSTOM_FIELD')"
          @update:model-value="selectField"
        />
        <Select
          v-if="choiceOptions"
          v-model="draftValue"
          :options="choiceOptions"
          :placeholder="t('CRM.FILTERS.CUSTOM_FIELD_VALUE')"
          :aria-label="t('CRM.FILTERS.CUSTOM_FIELD_VALUE')"
        />
        <Input
          v-else-if="field"
          v-model="draftValue"
          :type="field.attributeDisplayType === 'date' ? 'date' : 'text'"
          :inputmode="
            field.attributeDisplayType === 'number' ? 'decimal' : undefined
          "
          :label="t('CRM.FILTERS.CUSTOM_FIELD_VALUE')"
          maxlength="255"
        />
      </div>
    </Dialog>
  </div>
</template>
