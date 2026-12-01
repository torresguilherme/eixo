<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Draggable from 'vuedraggable';
import KanbanColumn from './KanbanColumn.vue';
import DealCard from './DealCard.vue';

const props = defineProps({
  stages: { type: Array, default: () => [] },
  deals: { type: Array, default: () => [] },
  currency: { type: String, default: '' },
  // Per-column pagination state keyed by stage id: { count, page, hasMore,
  // isLoading, error }. Optional so the board still renders from a flat list.
  stageMeta: { type: Object, default: () => ({}) },
});

const emit = defineEmits(['move', 'add-deal', 'deal-click', 'load-more']);

const { t } = useI18n();

const columns = ref([]);

const columnTotal = deals =>
  deals.reduce((total, deal) => total + (Number(deal.value) || 0), 0);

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

const handleChange = (change, stage) => {
  if (change.added) emit('move', change.added.element, stage);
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
      :total="columnTotal(column.deals)"
      :currency="currency"
      :total-count="stageMeta[column.stage.id]?.count"
      :has-more="Boolean(stageMeta[column.stage.id]?.hasMore)"
      :is-loading-more="Boolean(stageMeta[column.stage.id]?.isLoading)"
      :has-error="Boolean(stageMeta[column.stage.id]?.error)"
      @add="stage => emit('add-deal', stage)"
      @load-more="stage => emit('load-more', stage)"
    >
      <Draggable
        v-model="column.deals"
        :group="{ name: 'crm-deals' }"
        item-key="id"
        class="flex flex-col gap-2 min-h-[4rem]"
        filter=".crm-deal-locked"
        :prevent-on-filter="false"
        ghost-class="opacity-50"
        @change="change => handleChange(change, column.stage)"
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
