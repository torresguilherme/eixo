<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import ConditionRow from 'dashboard/components-next/filter/ConditionRow.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import FlowStepsEditor from './FlowStepsEditor.vue';
import FlowVariableConditionRow from './FlowVariableConditionRow.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import {
  buildDealCondition,
  buildDealFilterTypes,
  buildVariableCondition,
} from 'dashboard/helper/crm/automationFlowConditions';
import { useOperators } from 'dashboard/components-next/filter/operators';
import {
  buildActionStep,
  buildWaitStep,
} from 'dashboard/helper/crm/automationFlowPayload';

// An if step: a list of deal conditions plus two branches (`then` and `else`). Branches hold
// actions and waits only, so they reuse the same steps editor without the if option.
const props = defineProps({
  // Inside the editor's side panel: no card of its own and no move/remove buttons, which
  // the panel provides.
  embedded: { type: Boolean, default: false },
  actionTypes: { type: Array, required: true },
  actionDropdownValues: { type: Function, required: true },
  getConditionDropdownValues: { type: Function, required: true },
});

const emit = defineEmits(['remove', 'moveUp', 'moveDown']);

const step = defineModel({ type: Object, required: true });

const { t } = useI18n();
const { operators } = useOperators();

// An if step branches on the deal's own fields (`deal`) or on a value captured earlier in
// the run (`variable`), so a flow can route on what the contact answered. The two sources
// have their own condition editors because a deal attribute is picked from a fixed list
// while a variable is named freely.
const conditionSource = computed(
  () => step.value.payload?.condition_source || 'deal'
);

const conditionSources = computed(() => [
  { value: 'deal', label: t('CRM.AUTOMATIONS.IF.SOURCE_DEAL') },
  { value: 'variable', label: t('CRM.AUTOMATIONS.IF.SOURCE_VARIABLE') },
]);

const conditions = computed({
  get: () => step.value.payload?.conditions || [],
  set: value => {
    step.value = {
      ...step.value,
      payload: { ...step.value.payload, conditions: value },
    };
  },
});

const thenSteps = computed({
  get: () => step.value.payload?.then || [],
  set: value => {
    step.value = {
      ...step.value,
      payload: { ...step.value.payload, then: value },
    };
  },
});

const elseSteps = computed({
  get: () => step.value.payload?.else || [],
  set: value => {
    step.value = {
      ...step.value,
      payload: { ...step.value.payload, else: value },
    };
  },
});

const filterTypes = computed(() =>
  buildDealFilterTypes({
    t,
    operators,
    getConditionDropdownValues: props.getConditionDropdownValues,
  })
);

// Switching the source replaces the condition set, because a deal condition and a variable
// condition are not interchangeable; keeping stale rows would leave a branch that can never
// match. The default seed matches the chosen source.
const changeSource = source => {
  const seed =
    source === 'variable' ? buildVariableCondition() : buildDealCondition();
  step.value = {
    ...step.value,
    payload: {
      ...step.value.payload,
      condition_source: source,
      conditions: [seed],
    },
  };
};

const addCondition = () => {
  const seed =
    conditionSource.value === 'variable'
      ? buildVariableCondition()
      : buildDealCondition();
  conditions.value = [...conditions.value, seed];
};

const removeCondition = index => {
  conditions.value = conditions.value.filter((_, i) => i !== index);
};

// A branch may not hold another if, so it offers actions and waits only.
const branchAddOptions = [
  {
    key: 'action',
    icon: 'i-lucide-plus',
    color: 'blue',
    build: buildActionStep,
  },
  { key: 'wait', icon: 'i-lucide-timer', color: 'slate', build: buildWaitStep },
];
</script>

<template>
  <div
    class="flex gap-3"
    :class="
      embedded ? '' : 'p-3 bg-n-surface-1 border rounded-lg border-n-weak'
    "
  >
    <div v-if="!embedded" class="flex flex-col items-center pt-1">
      <span
        class="flex items-center justify-center rounded-full size-7 bg-n-violet-3 text-n-violet-11"
      >
        <Icon icon="i-lucide-git-branch" class="size-4" />
      </span>
    </div>

    <div class="flex-1 min-w-0 space-y-3">
      <div class="flex items-center justify-between gap-2">
        <span class="text-xs font-medium text-n-slate-11">
          {{ $t('CRM.AUTOMATIONS.IF.LABEL') }}
        </span>
        <div v-if="!embedded" class="flex items-center gap-1">
          <Button
            icon="i-lucide-chevron-up"
            slate
            xs
            faded
            :aria-label="$t('CRM.AUTOMATIONS.STEPS.MOVE_UP')"
            @click="emit('moveUp')"
          />
          <Button
            icon="i-lucide-chevron-down"
            slate
            xs
            faded
            :aria-label="$t('CRM.AUTOMATIONS.STEPS.MOVE_DOWN')"
            @click="emit('moveDown')"
          />
          <Button
            icon="i-lucide-trash-2"
            ruby
            xs
            faded
            :aria-label="$t('CRM.AUTOMATIONS.STEPS.REMOVE')"
            @click="emit('remove')"
          />
        </div>
      </div>

      <div class="space-y-2">
        <span class="text-xs font-medium text-n-slate-11">
          {{ $t('CRM.AUTOMATIONS.IF.CONDITIONS') }}
        </span>
        <div class="flex flex-col w-56 gap-1">
          <label class="text-xs font-medium text-n-slate-11">
            {{ $t('CRM.AUTOMATIONS.IF.SOURCE') }}
          </label>
          <Select
            :model-value="conditionSource"
            :options="conditionSources"
            @update:model-value="changeSource"
          />
        </div>
        <template v-if="conditionSource === 'variable'">
          <FlowVariableConditionRow
            v-for="(condition, i) in conditions"
            :key="i"
            v-model="conditions[i]"
            :show-query-operator="i > 0"
            @remove="removeCondition(i)"
          />
        </template>
        <template v-else>
          <ConditionRow
            v-for="(condition, i) in conditions"
            :key="i"
            v-model:attribute-key="conditions[i].attribute_key"
            v-model:filter-operator="conditions[i].filter_operator"
            v-model:query-operator="conditions[i].query_operator"
            v-model:values="conditions[i].values"
            :filter-types="filterTypes"
            :show-query-operator="i > 0"
            @remove="removeCondition(i)"
          />
        </template>
        <Button
          icon="i-lucide-plus"
          slate
          faded
          xs
          :label="$t('CRM.AUTOMATIONS.IF.ADD_CONDITION')"
          @click="addCondition"
        />
      </div>

      <div class="p-3 rounded-lg bg-n-teal-2/60">
        <span class="text-xs font-medium text-n-teal-11">
          {{ $t('CRM.AUTOMATIONS.IF.THEN') }}
        </span>
        <FlowStepsEditor
          v-model="thenSteps"
          :action-types="actionTypes"
          :action-dropdown-values="actionDropdownValues"
          :add-options="branchAddOptions"
          :nameable="false"
        />
      </div>

      <div class="p-3 rounded-lg bg-n-slate-2">
        <span class="text-xs font-medium text-n-slate-11">
          {{ $t('CRM.AUTOMATIONS.IF.ELSE') }}
        </span>
        <FlowStepsEditor
          v-model="elseSteps"
          :action-types="actionTypes"
          :action-dropdown-values="actionDropdownValues"
          :add-options="branchAddOptions"
          :nameable="false"
        />
      </div>
    </div>
  </div>
</template>
