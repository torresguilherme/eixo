<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Draggable from 'vuedraggable';
import KanbanColumn from './KanbanColumn.vue';
import DealCard from './DealCard.vue';
import { DEFAULT_DEAL_CURRENCY } from 'dashboard/helper/crm/constants';

const props = defineProps({
  stages: { type: Array, default: () => [] },
  deals: { type: Array, default: () => [] },
  // While the board is filtered a column shows only part of its deals, so a
  // reorder would save a partial order: only moves between stages count then.
  isFiltered: { type: Boolean, default: false },
});

const emit = defineEmits([
  'move',
  'reorder',
  'add-deal',
  'quick-add',
  'deal-click',
]);

const { t } = useI18n();

const columns = ref([]);

// Deals in a column can carry different currencies, so each column keeps one
// total per currency instead of summing them into a single misleading figure.
const columnTotals = deals => {
  const totals = new Map();
  deals.forEach(deal => {
    const currency = deal.currency || DEFAULT_DEAL_CURRENCY;
    const current = totals.get(currency) || 0;
    totals.set(currency, current + (Number(deal.value) || 0));
  });

  return [...totals.entries()]
    .sort(([a], [b]) => a.localeCompare(b))
    .map(([currency, amount]) => ({ currency, amount }));
};

const buildColumns = () => {
  columns.value = props.stages.map(stage => ({
    stage,
    deals: props.deals.filter(deal => deal.pipelineStageId === stage.id),
  }));
};

// Rebuild when the pipeline changes or a deal's stage/status changes, so the
// board always reflects the store after a move is confirmed.
const dealsSignature = computed(() =>
  props.deals
    .map(deal => `${deal.id}:${deal.pipelineStageId}:${deal.status}`)
    .join('|')
);

watch([() => props.stages, dealsSignature], buildColumns, { immediate: true });

const handleChange = (change, column) => {
  if (change.added) {
    emit('move', change.added.element, column.stage);
    return;
  }

  // Reordering inside the same stage: persist the new column order so it
  // survives a reload.
  if (change.moved && !props.isFiltered) {
    emit('reorder', {
      stage: column.stage,
      dealIds: column.deals.map(deal => deal.id),
    });
  }
};

defineExpose({ rebuild: buildColumns });
</script>

<template>
  <div class="flex h-full gap-4 p-4 overflow-x-auto">
    <KanbanColumn
      v-for="column in columns"
      :key="column.stage.id"
      :stage="column.stage"
      :count="column.deals.length"
      :totals="columnTotals(column.deals)"
      @add="stage => emit('add-deal', stage)"
      @quick-add="payload => emit('quick-add', payload)"
    >
      <Draggable
        v-model="column.deals"
        :group="{ name: 'crm-deals' }"
        item-key="id"
        class="flex flex-col gap-2 min-h-[4rem]"
        filter=".crm-deal-locked"
        :prevent-on-filter="false"
        ghost-class="opacity-50"
        @change="change => handleChange(change, column)"
      >
        <template #item="{ element }">
          <DealCard :deal="element" @click="deal => emit('deal-click', deal)" />
        </template>
        <template #footer>
          <p
            v-if="!column.deals.length"
            class="py-6 mb-0 text-xs text-center text-n-slate-10"
          >
            {{ t('CRM.PIPELINE.NO_DEALS') }}
          </p>
        </template>
      </Draggable>
    </KanbanColumn>
  </div>
</template>
