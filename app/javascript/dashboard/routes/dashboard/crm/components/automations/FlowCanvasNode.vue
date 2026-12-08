<script setup>
import { computed } from 'vue';
import FlowStepRow from './FlowStepRow.vue';

// One node on the Salesbot canvas: a positioned card that edits a single step and offers a
// drag handle to connect it to another node. The step body is the same row the list editor
// uses, so every step kind keeps its current editor.
defineProps({
  index: { type: Number, required: true },
  actionTypes: { type: Array, required: true },
  actionDropdownValues: { type: Function, required: true },
  getConditionDropdownValues: { type: Function, default: () => () => [] },
  availableLabels: { type: Array, default: () => [] },
  selected: { type: Boolean, default: false },
  connecting: { type: Boolean, default: false },
});

const emit = defineEmits(['drag-start', 'connect-start', 'select', 'remove']);

const model = defineModel({ type: Object, required: true });

const style = computed(() => ({
  left: `${model.value.positionX}px`,
  top: `${model.value.positionY}px`,
}));
</script>

<template>
  <div
    class="absolute w-72 rounded-xl bg-n-surface-1 border border-n-weak shadow-sm"
    :class="[
      selected ? 'outline outline-2 outline-n-brand' : '',
      connecting ? 'cursor-crosshair' : '',
    ]"
    :style="style"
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

    <div class="flex items-center justify-between px-2 pb-2">
      <button
        type="button"
        class="flex items-center justify-center size-4 rounded-full border-0 bg-n-brand text-white"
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
</template>
