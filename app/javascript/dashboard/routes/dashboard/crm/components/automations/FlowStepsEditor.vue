<script setup>
import { computed } from 'vue';
import Draggable from 'vuedraggable';
import Button from 'dashboard/components-next/button/Button.vue';
import {
  buildActionStep,
  buildAskStep,
  buildEndStep,
  buildGotoStep,
  buildIfStep,
  buildMessageStep,
  buildWaitStep,
} from 'dashboard/helper/crm/automationFlowPayload';
import FlowStepRow from './FlowStepRow.vue';

// The ordered list of steps a flow runs. Reordering is by drag (vuedraggable) or by the
// per-step move buttons, so the order is editable without relying on drag alone. The
// add options default to the top-level set (message, ask, action, wait, condition, jump,
// end); a branch editor passes a smaller set that omits conversation steps, the condition,
// the jump and the end.
defineProps({
  actionTypes: { type: Array, required: true },
  actionDropdownValues: { type: Function, required: true },
  getConditionDropdownValues: { type: Function, default: () => () => [] },
  // Branch steps are not nameable and cannot jump or end; a branch editor passes false.
  nameable: { type: Boolean, default: true },
  addOptions: {
    type: Array,
    default: () => [
      {
        key: 'message',
        icon: 'i-lucide-message-square',
        color: 'blue',
        build: buildMessageStep,
      },
      {
        key: 'ask',
        icon: 'i-lucide-message-circle-question',
        color: 'blue',
        build: buildAskStep,
      },
      {
        key: 'action',
        icon: 'i-lucide-plus',
        color: 'blue',
        build: buildActionStep,
      },
      {
        key: 'wait',
        icon: 'i-lucide-timer',
        color: 'slate',
        build: buildWaitStep,
      },
      {
        key: 'if',
        icon: 'i-lucide-git-branch',
        color: 'slate',
        build: buildIfStep,
      },
      {
        key: 'goto',
        icon: 'i-lucide-corner-down-right',
        color: 'slate',
        build: buildGotoStep,
      },
      {
        key: 'end',
        icon: 'i-lucide-circle-stop',
        color: 'slate',
        build: buildEndStep,
      },
    ],
  },
});

const steps = defineModel({ type: Array, required: true });

// The names of the top-level steps, so a goto can offer them as targets. A step's own name
// is excluded from its own list is not needed: a goto is not nameable, so it never appears.
const availableLabels = computed(() =>
  steps.value.map(step => step.label).filter(label => !!label)
);

const addStep = option => {
  steps.value = [...steps.value, option.build()];
};

const removeStep = index => {
  steps.value = steps.value.filter((_, i) => i !== index);
};

const moveStep = (index, direction) => {
  const target = index + direction;
  if (target < 0 || target >= steps.value.length) return;
  const next = [...steps.value];
  [next[index], next[target]] = [next[target], next[index]];
  steps.value = next;
};
</script>

<template>
  <div class="space-y-3">
    <Draggable
      v-model="steps"
      item-key="stepKey"
      handle=".drag-handle"
      ghost-class="opacity-40"
      :animation="150"
    >
      <template #item="{ index }">
        <div class="flex items-start gap-2 mb-3 last:mb-0">
          <span
            class="drag-handle flex items-center justify-center mt-4 cursor-grab text-n-slate-9 hover:text-n-slate-11"
            :aria-label="$t('CRM.AUTOMATIONS.STEPS.DRAG')"
          >
            <i class="i-lucide-grip-vertical size-4" />
          </span>
          <div class="flex-1 min-w-0">
            <FlowStepRow
              v-model="steps[index]"
              :action-types="actionTypes"
              :action-dropdown-values="actionDropdownValues"
              :get-condition-dropdown-values="getConditionDropdownValues"
              :available-labels="availableLabels"
              :nameable="nameable"
              @remove="removeStep(index)"
              @move-up="moveStep(index, -1)"
              @move-down="moveStep(index, 1)"
            />
          </div>
        </div>
      </template>
    </Draggable>

    <div class="flex flex-wrap items-center gap-2">
      <Button
        v-for="option in addOptions"
        :key="option.key"
        type="button"
        :color="option.color"
        :icon="option.icon"
        faded
        sm
        :label="$t(`CRM.AUTOMATIONS.STEPS.ADD_${option.key.toUpperCase()}`)"
        @click="addStep(option)"
      />
    </div>
  </div>
</template>
