<script setup>
import { computed, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import AutocompleteInput from 'dashboard/components-next/autocomplete/AutocompleteInput.vue';
import { suggestionList } from 'dashboard/helper/suggestions';
import Select from 'dashboard/components-next/select/Select.vue';
import ColorPicker from 'dashboard/components-next/colorpicker/ColorPicker.vue';
import {
  CRM_STAGE_TYPES,
  STAGE_COLOR_FALLBACK,
} from 'dashboard/helper/crm/constants';

const props = defineProps({
  isSubmitting: { type: Boolean, default: false },
  // Names of the stages already in the funnel, left out of the suggestions.
  existingNames: { type: Array, default: () => [] },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();
const nameSuggestions = computed(() =>
  suggestionList(t, 'CRM.SUGGESTIONS.STAGES', props.existingNames)
);

const dialogRef = ref(null);
const stage = ref(null);
const defaultPosition = ref(0);
const nameError = ref('');

const typeOptions = computed(() => [
  { value: CRM_STAGE_TYPES.OPEN, label: t('CRM.STAGE_TYPES.OPEN') },
  { value: CRM_STAGE_TYPES.WON, label: t('CRM.STAGE_TYPES.WON') },
  { value: CRM_STAGE_TYPES.LOST, label: t('CRM.STAGE_TYPES.LOST') },
]);

const form = reactive({
  name: '',
  stageType: CRM_STAGE_TYPES.OPEN,
  probability: '',
  color: STAGE_COLOR_FALLBACK,
  position: 0,
});

watch(
  () => [stage.value, defaultPosition.value],
  () => {
    const value = stage.value;
    form.name = value?.name || '';
    form.stageType = value?.stageType || CRM_STAGE_TYPES.OPEN;
    form.probability = value?.probability ?? '';
    form.color = value?.color || STAGE_COLOR_FALLBACK;
    form.position = value?.position ?? (defaultPosition.value || 0);
    nameError.value = '';
  },
  { immediate: true }
);

const open = (stageToEdit = null, position = 0) => {
  stage.value = stageToEdit || null;
  defaultPosition.value = position;
  dialogRef.value?.open();
};

const close = () => dialogRef.value?.close();

const handleConfirm = () => {
  if (!form.name.trim()) {
    nameError.value = t('CRM.COMMON.REQUIRED');
    return;
  }
  emit('submit', {
    id: stage.value?.id,
    name: form.name.trim(),
    stageType: form.stageType,
    probability: form.probability,
    color: form.color,
    position: form.position,
  });
};

defineExpose({ open, close });
</script>

<template>
  <Dialog
    ref="dialogRef"
    width="md"
    :title="
      stage?.id
        ? t('CRM.SETTINGS.STAGE_FORM.EDIT_TITLE')
        : t('CRM.SETTINGS.STAGE_FORM.CREATE_TITLE')
    "
    :confirm-button-label="t('CRM.SETTINGS.STAGE_FORM.SUBMIT')"
    :is-loading="isSubmitting"
    @confirm="handleConfirm"
  >
    <div class="flex flex-col gap-4">
      <AutocompleteInput
        v-model="form.name"
        :suggestions="nameSuggestions"
        :label="t('CRM.SETTINGS.STAGE_FORM.NAME')"
        :placeholder="t('CRM.SETTINGS.STAGE_FORM.NAME_PLACEHOLDER')"
        :message="nameError"
        :message-type="nameError ? 'error' : 'info'"
        autofocus
      />
      <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
        <div class="flex flex-col gap-1">
          <span class="text-sm font-medium text-n-slate-12">
            {{ t('CRM.SETTINGS.STAGE_FORM.TYPE') }}
          </span>
          <Select
            v-model="form.stageType"
            :options="typeOptions"
            :aria-label="t('CRM.SETTINGS.STAGE_FORM.TYPE')"
          />
        </div>
        <Input
          v-model="form.probability"
          type="number"
          min="0"
          max="100"
          :label="t('CRM.SETTINGS.STAGE_FORM.PROBABILITY')"
        />
      </div>
      <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
        <Input
          v-model="form.position"
          type="number"
          min="0"
          :label="t('CRM.SETTINGS.STAGE_FORM.POSITION')"
        />
        <div class="flex flex-col gap-1">
          <span class="text-sm font-medium text-n-slate-12">
            {{ t('CRM.SETTINGS.STAGE_FORM.COLOR') }}
          </span>
          <ColorPicker v-model="form.color" />
        </div>
      </div>
    </div>
  </Dialog>
</template>
