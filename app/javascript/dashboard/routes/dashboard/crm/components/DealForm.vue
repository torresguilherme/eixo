<script setup>
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import { computed, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useMapGetter } from 'dashboard/composables/store';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import AutocompleteInput from 'dashboard/components-next/autocomplete/AutocompleteInput.vue';
import { suggestionList } from 'dashboard/helper/suggestions';
import RelationSelect from './RelationSelect.vue';
import {
  DEFAULT_DEAL_CURRENCY,
  DEAL_CURRENCIES,
} from 'dashboard/helper/crm/constants';

const props = defineProps({
  deal: { type: Object, default: null },
  pipelines: { type: Array, default: () => [] },
  defaultPipelineId: { type: [Number, String], default: '' },
  defaultStageId: { type: [Number, String], default: '' },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();
const currentUser = useMapGetter('getCurrentUser');
const sourceSuggestions = computed(() =>
  suggestionList(t, 'CRM.SUGGESTIONS.SOURCES')
);

const isEdit = computed(() => Boolean(props.deal?.id));

const form = reactive({
  name: '',
  value: '',
  currency: DEFAULT_DEAL_CURRENCY,
  probability: '',
  expectedCloseDate: '',
  source: '',
  pipelineId: '',
  pipelineStageId: '',
  contactId: '',
  companyId: '',
  assigneeId: '',
});

const contactLabel = computed(() => props.deal?.contact?.name || '');
const companyLabel = computed(() => props.deal?.company?.name || '');
// A new deal starts with its creator as owner (the usual case, and the only
// one for someone who works alone); the field can still be changed or cleared.
const defaultAssigneeLabel = ref('');
const assigneeLabel = computed(
  () => props.deal?.assignee?.name || defaultAssigneeLabel.value
);

const nameError = computed(() =>
  form.name.trim() ? '' : t('CRM.FORM.REQUIRED')
);
// The required-name message waits until the field was left empty or a save
// was tried: an error on a form nobody has typed into yet reads as a failure.
const nameTouched = ref(false);
// Contacts or companies being created from their pickers.
const pendingRelations = ref(0);
const trackPending = isPending => {
  pendingRelations.value = Math.max(
    0,
    pendingRelations.value + (isPending ? 1 : -1)
  );
};
const shownNameError = computed(() =>
  nameTouched.value ? nameError.value : ''
);

const pipelineOptions = computed(() =>
  props.pipelines.map(pipeline => ({
    value: pipeline.id,
    label: pipeline.name,
  }))
);

const selectedPipeline = computed(
  () =>
    props.pipelines.find(pipeline => pipeline.id === Number(form.pipelineId)) ||
    null
);

const stageOptions = computed(() =>
  (selectedPipeline.value?.pipelineStages || []).map(stage => ({
    value: stage.id,
    label: stage.name,
  }))
);

// Currencies are a closed ISO 4217 list so every value can be formatted by
// Intl.NumberFormat. A legacy/edge value already on the deal is kept visible so
// editing does not silently change it.
const currencyOptions = computed(() => {
  const codes =
    form.currency && !DEAL_CURRENCIES.includes(form.currency)
      ? [...DEAL_CURRENCIES, form.currency]
      : DEAL_CURRENCIES;
  return codes.map(currency => ({ value: currency, label: currency }));
});

const firstStageId = pipelineId => {
  const pipeline = props.pipelines.find(item => item.id === Number(pipelineId));
  return pipeline?.pipelineStages?.[0]?.id || '';
};

// A deal cannot exist outside a stage, so a new deal starts in the requested
// pipeline/stage, falling back to the default pipeline and its first stage.
const applyPipelineDefaults = () => {
  const fallbackPipeline =
    props.pipelines.find(pipeline => pipeline.isDefault) || props.pipelines[0];
  form.pipelineId = props.defaultPipelineId || fallbackPipeline?.id || '';
  form.pipelineStageId = props.defaultStageId || firstStageId(form.pipelineId);
};

const resetForm = () => {
  const deal = props.deal || {};
  form.name = deal.name || '';
  form.value = deal.value ?? '';
  form.currency = deal.currency || DEFAULT_DEAL_CURRENCY;
  form.probability = deal.probability ?? '';
  form.expectedCloseDate = deal.expectedCloseDate || '';
  form.source = deal.source || '';
  form.pipelineId = deal.pipelineId || '';
  form.pipelineStageId = deal.pipelineStageId || '';
  if (!isEdit.value) applyPipelineDefaults();
  form.contactId = deal.contactId || '';
  form.companyId = deal.companyId || '';
  form.assigneeId = deal.assigneeId || '';
  defaultAssigneeLabel.value = '';
  if (!isEdit.value && currentUser.value?.id) {
    form.assigneeId = currentUser.value.id;
    defaultAssigneeLabel.value = currentUser.value.name || '';
  }
  nameTouched.value = false;
};

watch(
  () => [props.deal, props.defaultPipelineId, props.defaultStageId],
  resetForm,
  { immediate: true }
);

// Pipelines can arrive after the form opened; fill in the defaults then
// without touching anything the user already picked.
watch(
  () => props.pipelines,
  () => {
    if (!isEdit.value && !form.pipelineStageId) applyPipelineDefaults();
  }
);

const stageError = computed(() =>
  form.pipelineStageId ? '' : t('CRM.FORM.REQUIRED')
);

const handlePipelineChange = value => {
  if (Number(value) === Number(form.pipelineId)) return;
  form.pipelineId = value;
  form.pipelineStageId = firstStageId(value);
};

const handleSubmit = () => {
  nameTouched.value = true;
  if (nameError.value || stageError.value || pendingRelations.value) return;
  // Include the id when editing so callers can route the payload to update
  // instead of create. It is undefined for a new deal.
  emit('submit', { ...form, id: props.deal?.id });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.name"
      :label="t('CRM.FORM.NAME')"
      :placeholder="t('CRM.FORM.NAME_PLACEHOLDER')"
      :message="shownNameError"
      :message-type="shownNameError ? 'error' : 'info'"
      autofocus
      @blur="nameTouched = true"
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <MoneyInput
        v-model="form.value"
        :currency="form.currency"
        :label="t('CRM.FORM.VALUE')"
      />
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.FORM.CURRENCY') }}
        </span>
        <Select
          v-model="form.currency"
          :options="currencyOptions"
          :aria-label="t('CRM.FORM.CURRENCY')"
          class="w-full"
        />
      </label>
      <Input
        v-model="form.probability"
        type="number"
        min="0"
        max="100"
        :label="t('CRM.FORM.PROBABILITY')"
        :message="t('CRM.FORM.PROBABILITY_HINT')"
      />
      <Input
        v-model="form.expectedCloseDate"
        type="date"
        :label="t('CRM.FORM.EXPECTED_CLOSE_DATE')"
      />
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.FORM.PIPELINE') }}
        </span>
        <Select
          :model-value="form.pipelineId"
          :options="pipelineOptions"
          :disabled="isEdit || !pipelineOptions.length"
          :aria-label="t('CRM.FORM.PIPELINE')"
          class="w-full"
          @update:model-value="handlePipelineChange"
        />
      </label>
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.FORM.STAGE') }}
        </span>
        <Select
          v-model="form.pipelineStageId"
          :options="stageOptions"
          :disabled="isEdit || !stageOptions.length"
          :aria-label="t('CRM.FORM.STAGE')"
          class="w-full"
        />
      </label>
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.FORM.CONTACT') }}
        </span>
        <RelationSelect
          v-model="form.contactId"
          kind="contact"
          creatable
          :label="contactLabel"
          :placeholder="t('CRM.FORM.CONTACT')"
          @pending="trackPending"
        />
      </label>
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.FORM.COMPANY') }}
        </span>
        <RelationSelect
          v-model="form.companyId"
          kind="company"
          creatable
          :label="companyLabel"
          :placeholder="t('CRM.FORM.COMPANY')"
          @pending="trackPending"
        />
      </label>
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.FORM.OWNER') }}
        </span>
        <RelationSelect
          v-model="form.assigneeId"
          kind="assignee"
          :label="assigneeLabel"
          :placeholder="t('CRM.FORM.OWNER')"
        />
      </label>
    </div>

    <AutocompleteInput
      v-model="form.source"
      :suggestions="sourceSuggestions"
      :label="t('CRM.FORM.SOURCE')"
      :maxlength="255"
    />

    <div class="flex items-center justify-end gap-2">
      <Button
        type="button"
        variant="outline"
        color="slate"
        :label="t('CRM.COMMON.CANCEL')"
        @click="emit('cancel')"
      />
      <Button
        type="submit"
        color="blue"
        :label="t('CRM.FORM.SUBMIT')"
        :is-loading="isSubmitting || pendingRelations > 0"
        :disabled="Boolean(stageError) || pendingRelations > 0"
      />
    </div>
  </form>
</template>
