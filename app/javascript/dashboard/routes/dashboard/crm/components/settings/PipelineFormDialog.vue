<script setup>
import { computed, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import AutocompleteInput from 'dashboard/components-next/autocomplete/AutocompleteInput.vue';
import { suggestionList } from 'dashboard/helper/suggestions';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import Checkbox from 'dashboard/components-next/checkbox/Checkbox.vue';

defineProps({
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const { t } = useI18n();
const nameSuggestions = computed(() =>
  suggestionList(t, 'CRM.SUGGESTIONS.PIPELINES')
);

const dialogRef = ref(null);
const pipeline = ref(null);

const form = reactive({
  name: '',
  description: '',
  isDefault: false,
});

const nameError = ref('');

watch(
  () => pipeline.value,
  value => {
    form.name = value?.name || '';
    form.description = value?.description || '';
    form.isDefault = Boolean(value?.isDefault);
    nameError.value = '';
  }
);

const open = pipelineToEdit => {
  pipeline.value = pipelineToEdit || null;
  dialogRef.value?.open();
};

const close = () => dialogRef.value?.close();

const handleConfirm = () => {
  if (!form.name.trim()) {
    nameError.value = t('CRM.COMMON.REQUIRED');
    return;
  }
  emit('submit', {
    id: pipeline.value?.id,
    name: form.name.trim(),
    description: form.description,
    isDefault: form.isDefault,
  });
};

defineExpose({ open, close });
</script>

<template>
  <Dialog
    ref="dialogRef"
    width="md"
    :title="
      pipeline?.id
        ? t('CRM.SETTINGS.PIPELINE_FORM.EDIT_TITLE')
        : t('CRM.SETTINGS.PIPELINE_FORM.CREATE_TITLE')
    "
    :confirm-button-label="t('CRM.SETTINGS.PIPELINE_FORM.SUBMIT')"
    :is-loading="isSubmitting"
    @confirm="handleConfirm"
  >
    <div class="flex flex-col gap-4">
      <AutocompleteInput
        v-model="form.name"
        :suggestions="nameSuggestions"
        :label="t('CRM.SETTINGS.PIPELINE_FORM.NAME')"
        :placeholder="t('CRM.SETTINGS.PIPELINE_FORM.NAME_PLACEHOLDER')"
        :message="nameError"
        :message-type="nameError ? 'error' : 'info'"
        autofocus
      />
      <TextArea
        v-model="form.description"
        :label="t('CRM.SETTINGS.PIPELINE_FORM.DESCRIPTION')"
        :max-length="255"
        show-character-count
      />
      <label class="flex items-center gap-2 cursor-pointer">
        <Checkbox v-model="form.isDefault" />
        <span class="text-sm text-n-slate-12">
          {{ t('CRM.SETTINGS.PIPELINE_FORM.IS_DEFAULT') }}
        </span>
      </label>
    </div>
  </Dialog>
</template>
