<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Draggable from 'vuedraggable';
import KanbanColumn from './KanbanColumn.vue';
import DealCard from './DealCard.vue';
import {
  CRM_STAGE_TYPES,
  DEFAULT_DEAL_CURRENCY,
} from 'dashboard/helper/crm/constants';
import { dealStageColor } from 'dashboard/helper/crm/dealFormatters';

const props = defineProps({
  stages: { type: Array, default: () => [] },
  deals: { type: Array, default: () => [] },
  // While the board is filtered a column shows only part of its deals, so a
  // reorder would save a partial order: only moves between stages count then.
  isFiltered: { type: Boolean, default: false },
  // Won/lost columns only fill up over time: hidden, a deal is closed by
  // dropping it on the bar that shows up at the bottom while dragging.
  showClosed: { type: Boolean, default: true },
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
const isDragging = ref(false);

// Deals an automation moved (an accepted proposal, a paid charge) while the
// board was open: their stage changed in the data without a drag here.
const lastStageById = new Map();
const draggedIds = new Set();
const autoMovedIds = ref(new Set());
const trackStageChanges = deals => {
  const moved = new Set(autoMovedIds.value);
  deals.forEach(deal => {
    const before = lastStageById.get(deal.id);
    if (
      before !== undefined &&
      before !== deal.pipelineStageId &&
      !draggedIds.has(deal.id)
    ) {
      moved.add(deal.id);
    }
    lastStageById.set(deal.id, deal.pipelineStageId);
  });
  draggedIds.clear();
  autoMovedIds.value = moved;
};

const isClosedStage = stage =>
  [CRM_STAGE_TYPES.WON, CRM_STAGE_TYPES.LOST].includes(stage.stageType);
const visibleStages = computed(() =>
  props.showClosed
    ? props.stages
    : props.stages.filter(stage => !isClosedStage(stage))
);

// Drop targets for closing a deal, one per won/lost stage. Each holds the
// dropped card only until the move is emitted.
const closeZones = ref([]);
const buildCloseZones = () => {
  closeZones.value = props.stages
    .filter(isClosedStage)
    .map(stage => ({ stage, deals: [] }));
};

const handleZoneChange = (change, zone) => {
  if (!change.added) return;
  draggedIds.add(change.added.element.id);
  zone.deals = [];
  emit('move', change.added.element, zone.stage);
};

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
  buildCloseZones();
  columns.value = visibleStages.value.map(stage => ({
    stage,
    deals: props.deals.filter(deal => deal.pipelineStageId === stage.id),
  }));
};

watch(
  [() => props.stages, () => props.showClosed, () => props.deals],
  buildColumns,
  {
    immediate: true,
  }
);
watch(() => props.deals, trackStageChanges, { immediate: true });

const handleChange = (change, column) => {
  if (change.added) {
    draggedIds.add(change.added.element.id);
    autoMovedIds.value.delete(change.added.element.id);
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
  <div class="relative h-full">
    <div class="flex h-full gap-3 p-3 overflow-x-auto sm:px-6">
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
          :sort="!isFiltered"
          item-key="id"
          class="flex flex-col gap-2 min-h-[4rem]"
          filter=".crm-deal-locked"
          :prevent-on-filter="false"
          ghost-class="opacity-50"
          @start="isDragging = true"
          @end="isDragging = false"
          @change="change => handleChange(change, column)"
        >
          <template #item="{ element }">
            <DealCard
              :deal="element"
              :is-auto-moved="autoMovedIds.has(element.id)"
              @click="deal => emit('deal-click', deal)"
            />
          </template>
          <template #footer>
            <p
              v-if="!column.deals.length"
              class="py-3 mb-0 text-xs text-center text-n-slate-10"
            >
              {{ t('CRM.PIPELINE.NO_DEALS') }}
            </p>
          </template>
        </Draggable>
      </KanbanColumn>
    </div>
    <div
      v-show="isDragging && closeZones.length"
      class="absolute inset-x-4 bottom-4 z-20 flex gap-3"
    >
      <Draggable
        v-for="zone in closeZones"
        :key="zone.stage.id"
        v-model="zone.deals"
        :group="{ name: 'crm-deals', pull: false, put: true }"
        item-key="id"
        class="flex items-center justify-center flex-1 h-16 text-sm font-medium border-2 border-dashed rounded-lg bg-n-solid-1 [&>article]:hidden"
        :style="{
          borderColor: dealStageColor(zone.stage),
          color: dealStageColor(zone.stage),
        }"
        :data-stage-type="zone.stage.stageType"
        @change="change => handleZoneChange(change, zone)"
      >
        <template #item>
          <span />
        </template>
        <template #header>
          <span class="flex items-center gap-2 pointer-events-none">
            <span
              :class="
                zone.stage.stageType === 'won'
                  ? 'i-lucide-trophy'
                  : 'i-lucide-circle-x'
              "
              class="size-4"
            />
            {{ zone.stage.name }}
          </span>
        </template>
      </Draggable>
    </div>
  </div>
</template>
