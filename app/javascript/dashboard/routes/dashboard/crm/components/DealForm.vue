<script setup>
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import RelationSelect from './RelationSelect.vue';
import { DEFAULT_DEAL_CURRENCY } from 'dashboard/helper/crm/constants';

const props = defineProps({
  deal: { type: Object, default: null },
  pipelines: { type: Array, default: () => [] },
  defaultPipelineId: { type: [Number, String], default: '' },
  defaultStageId: { type: [Number, String], default: '' },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();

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
const assigneeLabel = computed(() => props.deal?.assignee?.name || '');

const nameError = computed(() =>
  form.name.trim() ? '' : t('CRM.FORM.REQUIRED')
);

const pipelineOptions = computed(() =>
  props.pipelines.map(pipeline => ({
    value: pipeline.id,
    label: pipeline.name,
  }))
);

const selectedPipeline = computed(
  () =>
    props.pipelines.find(
      pipeline => pipeline.id === Number(form.pipelineId)
    ) || null
);

const stageOptions = computed(() =>
  (selectedPipeline.value?.pipelineStages || []).map(stage => ({
    value: stage.id,
    label: stage.name,
  }))
);

const resetForm = () => {
  const deal = props.deal || {};
  form.name = deal.name || '';
  form.value = deal.value ?? '';
  form.currency = deal.currency || DEFAULT_DEAL_CURRENCY;
  form.probability = deal.probability ?? '';
  form.expectedCloseDate = deal.expectedCloseDate || '';
  form.source = deal.source || '';
  form.pipelineId = deal.pipelineId || props.defaultPipelineId || '';
  form.pipelineStageId = deal.pipelineStageId || props.defaultStageId || '';
  form.contactId = deal.contactId || '';
  form.companyId = deal.companyId || '';
  form.assigneeId = deal.assigneeId || '';
};

watch(() => props.deal, resetForm, { immediate: true });

const handlePipelineChange = value => {
  if (Number(value) === Number(form.pipelineId)) return;
  form.pipelineId = value;
  form.pipelineStageId = '';
};

const handleSubmit = () => {
  if (nameError.value) return;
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
      :message="nameError"
      :message-type="nameError ? 'error' : 'info'"
      autofocus
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input
        v-model="form.value"
        type="number"
        min="0"
        :label="t('CRM.FORM.VALUE')"
      />
      <Input
        v-model="form.currency"
        :label="t('CRM.FORM.CURRENCY')"
        placeholder="USD"
      />
      <Input
        v-model="form.probability"
        type="number"
        min="0"
        max="100"
        :label="t('CRM.FORM.PROBABILITY')"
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
          :label="contactLabel"
          :placeholder="t('CRM.FORM.CONTACT')"
        />
      </label>
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.FORM.COMPANY') }}
        </span>
        <RelationSelect
          v-model="form.companyId"
          kind="company"
          :label="companyLabel"
          :placeholder="t('CRM.FORM.COMPANY')"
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

    <TextArea
      v-model="form.source"
      :label="t('CRM.FORM.SOURCE')"
      :max-length="255"
      show-character-count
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
        :is-loading="isSubmitting"
        :disabled="Boolean(nameError)"
      />
    </div>
  </form>
</template>
