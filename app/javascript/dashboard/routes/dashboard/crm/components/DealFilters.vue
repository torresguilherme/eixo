<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import RelationSelect from './RelationSelect.vue';
import {
  CRM_DEAL_LIST_ORDERS,
  CRM_DEAL_STATUSES,
} from 'dashboard/helper/crm/constants';

const props = defineProps({
  filters: { type: Object, required: true },
  pipelines: { type: Array, default: () => [] },
  stages: { type: Array, default: () => [] },
  showPeriod: { type: Boolean, default: false },
  showContact: { type: Boolean, default: false },
});

const emit = defineEmits(['update:filters', 'clear']);

const { t } = useI18n();

const pipelineOptions = computed(() =>
  props.pipelines.map(pipeline => ({
    value: pipeline.id,
    label: pipeline.name,
  }))
);

const stageOptions = computed(() =>
  props.stages.map(stage => ({ value: stage.id, label: stage.name }))
);

const statusOptions = computed(() => [
  { value: CRM_DEAL_STATUSES.OPEN, label: t('CRM.DEAL_STATUS.OPEN') },
  { value: CRM_DEAL_STATUSES.WON, label: t('CRM.DEAL_STATUS.WON') },
  { value: CRM_DEAL_STATUSES.LOST, label: t('CRM.DEAL_STATUS.LOST') },
]);

const sortOptions = computed(() => [
  { value: '', label: t('CRM.FILTERS.SORT') },
  { value: CRM_DEAL_LIST_ORDERS.NEWEST, label: t('CRM.FILTERS.SORT_NEWEST') },
  { value: CRM_DEAL_LIST_ORDERS.OLDEST, label: t('CRM.FILTERS.SORT_OLDEST') },
]);

const update = patch => emit('update:filters', { ...props.filters, ...patch });
</script>

<template>
  <div class="flex flex-wrap items-end gap-3">
    <div class="flex flex-col gap-1 min-w-[12rem]">
      <Input
        :model-value="filters.search"
        type="search"
        size="sm"
        :placeholder="t('CRM.DEALS.SEARCH_PLACEHOLDER')"
        :custom-input-class="['!ps-8']"
        @update:model-value="value => update({ search: value })"
      >
        <template #prefix>
          <Icon
            icon="i-lucide-search"
            class="absolute -translate-y-1/2 text-n-slate-11 size-4 top-1/2 start-2"
          />
        </template>
      </Input>
    </div>

    <Select
      v-if="pipelines.length"
      :model-value="filters.pipelineId"
      :options="pipelineOptions"
      :placeholder="t('CRM.FILTERS.PIPELINE')"
      :aria-label="t('CRM.FILTERS.PIPELINE')"
      @update:model-value="
        value => update({ pipelineId: value, pipelineStageId: '' })
      "
    />

    <Select
      :model-value="filters.pipelineStageId"
      :options="stageOptions"
      :placeholder="t('CRM.FILTERS.STAGE')"
      :aria-label="t('CRM.FILTERS.STAGE')"
      :disabled="!stageOptions.length"
      @update:model-value="value => update({ pipelineStageId: value })"
    />

    <Select
      :model-value="filters.status"
      :options="statusOptions"
      :placeholder="t('CRM.FILTERS.STATUS')"
      :aria-label="t('CRM.FILTERS.STATUS')"
      @update:model-value="value => update({ status: value })"
    />

    <div class="min-w-[12rem]">
      <RelationSelect
        :model-value="filters.assigneeId"
        kind="assignee"
        include-unassigned
        :placeholder="t('CRM.FILTERS.ASSIGNEE')"
        @update:model-value="value => update({ assigneeId: value })"
      />
    </div>

    <div v-if="showContact" class="min-w-[12rem]">
      <RelationSelect
        :model-value="filters.contactId"
        kind="contact"
        :placeholder="t('CRM.FILTERS.CONTACT')"
        @update:model-value="value => update({ contactId: value })"
      />
    </div>

    <div v-if="showPeriod" class="flex items-end gap-2">
      <Input
        :model-value="filters.from"
        type="date"
        size="sm"
        :label="t('CRM.FILTERS.FROM')"
        @update:model-value="value => update({ from: value })"
      />
      <Input
        :model-value="filters.to"
        type="date"
        size="sm"
        :label="t('CRM.FILTERS.TO')"
        @update:model-value="value => update({ to: value })"
      />
    </div>

    <Select
      :model-value="filters.sort"
      :options="sortOptions"
      :aria-label="t('CRM.FILTERS.SORT')"
      @update:model-value="value => update({ sort: value })"
    />

    <Button
      variant="ghost"
      color="slate"
      size="sm"
      icon="i-lucide-filter-x"
      :label="t('CRM.FILTERS.CLEAR')"
      @click="emit('clear')"
    />
  </div>
</template>
