<script setup>
import { computed, onBeforeUnmount, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import { CRM_STAGE_TYPES } from 'dashboard/helper/crm/constants';
import RelationSelect from './RelationSelect.vue';

const props = defineProps({
  selection: { type: Array, required: true },
  pipelines: { type: Array, required: true },
});
const emit = defineEmits(['complete', 'clear']);
const { t } = useI18n();
const editor = ref(null);
const operation = ref('assignee');
const value = ref('');
const clearValue = ref(false);
const pending = ref(false);
const report = ref(null);
let mounted = true;

const openStages = computed(() => {
  const ids = new Set(props.selection.map(deal => deal.pipelineId));
  if (ids.size !== 1) return [];

  const pipeline = props.pipelines.find(item => ids.has(item.id));
  return (pipeline?.pipelineStages || [])
    .filter(stage => stage.stageType === CRM_STAGE_TYPES.OPEN)
    .map(stage => ({ value: stage.id, label: stage.name }));
});

const operations = computed(() => [
  { value: 'assignee', label: t('CRM.FILTERS.ASSIGNEE') },
  ...(openStages.value.length
    ? [{ value: 'stage', label: t('CRM.FILTERS.STAGE') }]
    : []),
  {
    value: 'expected_close_date',
    label: t('CRM.DEAL_DETAIL.FIELDS.EXPECTED_CLOSE_DATE'),
  },
  { value: 'source', label: t('CRM.DEAL_DETAIL.FIELDS.SOURCE') },
]);

const statusLabels = computed(() => ({
  stale: t('CRM.BULK.STALE'),
  unavailable: t('CRM.BULK.UNAVAILABLE'),
  invalid: t('CRM.BULK.INVALID'),
}));

const canSubmit = computed(
  () =>
    props.selection.length > 0 &&
    (operation.value === 'stage'
      ? openStages.value.some(stage => stage.value === value.value)
      : Boolean(value.value) || clearValue.value)
);

const selectOperation = next => {
  operation.value = next;
  value.value = '';
  clearValue.value = false;
};

const open = () => {
  report.value = null;
  selectOperation('assignee');
  editor.value.open();
};

defineExpose({ open });

const submit = async () => {
  if (report.value) {
    editor.value.close();
    return;
  }
  if (pending.value || !canSubmit.value) return;
  pending.value = true;
  const names = new Map(props.selection.map(deal => [deal.id, deal.name]));
  try {
    const { data } = await CrmDealsAPI.bulkEdit({
      operation: operation.value,
      value: clearValue.value ? '' : value.value,
      records: props.selection.map(({ id, revision }) => ({ id, revision })),
    });
    if (!mounted) return;

    const updated = data.payload.filter(item => item.status === 'updated');
    const failures = data.payload.filter(item => item.status !== 'updated');
    const summary = t('CRM.BULK.RESULT', {
      updated: updated.length,
      failed: failures.length,
    });
    if (failures.length) {
      report.value = {
        summary,
        failures: failures.map(item => ({ ...item, name: names.get(item.id) })),
      };
    } else {
      editor.value.close();
      useAlert(summary);
    }
    emit('complete', [...names.keys()]);
  } catch {
    if (mounted) useAlert(t('CRM.BULK.ERROR'));
  } finally {
    pending.value = false;
  }
};

onBeforeUnmount(() => {
  mounted = false;
});
</script>

<template>
  <div
    v-if="selection.length"
    class="flex flex-wrap items-center gap-2 px-6 py-2 border-b border-n-weak"
  >
    <span class="text-sm text-n-slate-11" aria-live="polite">
      {{ t('CRM.BULK.SELECTED', selection.length) }}
    </span>
    <Button
      size="sm"
      variant="ghost"
      icon="i-lucide-pencil"
      :label="t('CRM.BULK.EDIT')"
      @click="open"
    />
    <Button
      size="sm"
      variant="ghost"
      color="slate"
      icon="i-lucide-x"
      :label="t('CRM.BULK.CLEAR')"
      @click="emit('clear')"
    />
  </div>
  <Dialog
    ref="editor"
    width="sm"
    :title="t('CRM.BULK.EDIT')"
    :is-loading="pending"
    :disable-close="pending"
    :show-cancel-button="!report"
    :confirm-button-label="report ? t('CRM.BULK.DONE') : t('CRM.BULK.APPLY')"
    :disable-confirm-button="!report && !canSubmit"
    @confirm="submit"
  >
    <div v-if="report" aria-live="polite" class="flex flex-col gap-2 text-sm">
      <p class="mb-0 text-n-slate-12">{{ report.summary }}</p>
      <ul class="max-h-48 overflow-y-auto text-n-slate-11">
        <li
          v-for="item in report.failures"
          :key="item.id"
          class="flex flex-col gap-0.5"
        >
          <span class="text-n-slate-12">{{ item.name }}</span>
          <span>{{ statusLabels[item.status] }}</span>
        </li>
      </ul>
    </div>
    <div v-else class="flex flex-col gap-3">
      <Select
        :model-value="operation"
        :options="operations"
        :disabled="pending"
        :aria-label="t('CRM.BULK.PROPERTY')"
        @update:model-value="selectOperation"
      />
      <RelationSelect
        v-if="operation === 'assignee'"
        v-model="value"
        kind="assignee"
        include-unassigned
        :disabled="pending"
        :placeholder="t('CRM.FILTERS.ASSIGNEE')"
      />
      <Select
        v-else-if="operation === 'stage'"
        v-model="value"
        :options="openStages"
        :disabled="pending"
        :placeholder="t('CRM.FILTERS.STAGE')"
        :aria-label="t('CRM.FILTERS.STAGE')"
      />
      <template v-else>
        <Input
          v-model="value"
          :type="operation === 'expected_close_date' ? 'date' : 'text'"
          :label="
            operation === 'expected_close_date'
              ? t('CRM.DEAL_DETAIL.FIELDS.EXPECTED_CLOSE_DATE')
              : t('CRM.DEAL_DETAIL.FIELDS.SOURCE')
          "
          :disabled="pending || clearValue"
          maxlength="255"
        />
        <label class="flex items-center gap-2 text-sm text-n-slate-12">
          <input v-model="clearValue" type="checkbox" :disabled="pending" />
          {{
            operation === 'expected_close_date'
              ? t('CRM.BULK.CLEAR_DATE')
              : t('CRM.BULK.CLEAR_SOURCE')
          }}
        </label>
      </template>
    </div>
  </Dialog>
</template>
