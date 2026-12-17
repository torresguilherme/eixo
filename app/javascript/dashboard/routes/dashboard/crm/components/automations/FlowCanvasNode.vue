<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue';
import FlowStepRow from './FlowStepRow.vue';

// One node on the Salesbot canvas: a positioned card that edits a single step and offers a
// drag handle to connect it to another node. The step body is the same row the list editor
// uses, so every step kind keeps its current editor. The card reports its real height so the
// canvas can attach arrows to its actual bottom edge.
defineProps({
  index: { type: Number, required: true },
  actionTypes: { type: Array, required: true },
  actionDropdownValues: { type: Function, required: true },
  getConditionDropdownValues: { type: Function, default: () => () => [] },
  availableLabels: { type: Array, default: () => [] },
  selected: { type: Boolean, default: false },
  connecting: { type: Boolean, default: false },
});

const emit = defineEmits([
  'drag-start',
  'connect-start',
  'select',
  'remove',
  'resize',
  'insert-after',
]);

const model = defineModel({ type: Object, required: true });

const cardRef = ref(null);
let observer = null;

onMounted(() => {
  if (!cardRef.value || typeof ResizeObserver === 'undefined') return;
  observer = new ResizeObserver(entries => {
    const entry = entries[0];
    if (entry) emit('resize', entry.contentRect.height);
  });
  observer.observe(cardRef.value);
});

onBeforeUnmount(() => observer?.disconnect());

const style = computed(() => ({
  left: `${model.value.positionX}px`,
  top: `${model.value.positionY}px`,
}));

// An if step branches into two labelled outputs, so the card shows where each path leaves;
// every other step has a single continue handle.
const isCondition = computed(() => model.value.kind === 'if');
</script>

<template>
  <div class="absolute" :style="style">
    <div
      ref="cardRef"
      class="rounded-lg bg-n-surface-1 border border-n-weak shadow-sm w-72"
      :class="[
        selected ? 'outline outline-2 outline-n-brand' : '',
        connecting ? 'cursor-crosshair' : '',
      ]"
      @pointerdown="emit('select')"
    >
      <button
        type="button"
        class="flex items-center gap-2 w-full px-2 py-1.5 cursor-grab border-0 rounded-t-xl bg-n-alpha-black2 text-n-slate-11"
        @pointerdown.stop="emit('drag-start', $event)"
      >
        <i class="i-lucide-grip-vertical size-3.5" />
        <span class="text-xs font-medium">
          {{ $t('CRM.AUTOMATIONS.CANVAS.DRAG_NODE') }}
        </span>
      </button>

      <div class="p-2">
        <FlowStepRow
          v-model="model"
          :action-types="actionTypes"
          :action-dropdown-values="actionDropdownValues"
          :get-condition-dropdown-values="getConditionDropdownValues"
          :available-labels="availableLabels"
          @remove="emit('remove')"
        />
      </div>

      <!-- An if step leaves on two labelled paths (then/else); other steps leave on one. -->
      <div
        v-if="isCondition"
        class="flex items-center justify-between gap-2 px-2 pb-2"
      >
        <button
          type="button"
          class="flex items-center gap-1 px-2 py-0.5 text-[10px] font-medium rounded-full border-0 bg-n-teal-3 text-n-teal-11"
          :aria-label="$t('CRM.AUTOMATIONS.IF.THEN')"
          @pointerdown.stop="emit('connect-start', $event)"
        >
          <i class="i-lucide-plus size-3" />
          {{ $t('CRM.AUTOMATIONS.IF.THEN') }}
        </button>
        <button
          type="button"
          class="flex items-center gap-1 px-2 py-0.5 text-[10px] font-medium rounded-full border-0 bg-n-slate-3 text-n-slate-11"
          :aria-label="$t('CRM.AUTOMATIONS.IF.ELSE')"
          @pointerdown.stop="emit('connect-start', $event)"
        >
          <i class="i-lucide-plus size-3" />
          {{ $t('CRM.AUTOMATIONS.IF.ELSE') }}
        </button>
      </div>

      <div v-else class="flex items-center justify-between px-2 pb-2">
        <button
          type="button"
          class="flex items-center justify-center size-4 rounded-full border-0 bg-n-brand-solid text-white"
          :aria-label="$t('CRM.AUTOMATIONS.CANVAS.CONNECT')"
          @pointerdown.stop="emit('connect-start', $event)"
        >
          <i class="i-lucide-plus size-3" />
        </button>
        <span class="text-[10px] text-n-slate-10">
          {{ $t('CRM.AUTOMATIONS.CANVAS.NODE_INDEX', { index: index + 1 }) }}
        </span>
      </div>
    </div>

    <!-- Insert the next step right below this one, the way Salesbot chains actions. -->
    <div class="flex justify-start ps-1">
      <button
        type="button"
        class="flex items-center justify-center w-6 h-6 mt-2 transition-colors rounded-full border border-dashed bg-n-surface-1 border-n-weak text-n-slate-10 hover:text-n-brand hover:border-n-brand"
        :aria-label="$t('CRM.AUTOMATIONS.CANVAS.ADD_NEXT')"
        @pointerdown.stop
        @click.stop="emit('insert-after')"
      >
        <i class="i-lucide-plus size-3.5" />
      </button>
    </div>
  </div>
</template>
