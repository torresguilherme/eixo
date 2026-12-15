<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import { VARIABLE_CONDITION_OPERATORS } from 'dashboard/helper/crm/automationFlowConditions';

// One condition inside a branch on a captured value (`if` with the `variable` source): the
// name of a run variable (usually an earlier ask's target), an operator and the value to
// compare against. Kept separate from ConditionRow, which edits the fixed deal attribute
// set; here the attribute is a free-text variable name.
defineProps({
  showQueryOperator: { type: Boolean, default: false },
});

const emit = defineEmits(['remove']);

const condition = defineModel({ type: Object, required: true });

const { t } = useI18n();

// Each operator carries its own translated label so the select reads without a dynamic key.
const OPERATOR_LABELS = {
  equal_to: 'FILTER.OPERATOR_LABELS.equal_to',
  not_equal_to: 'FILTER.OPERATOR_LABELS.not_equal_to',
  is_present: 'FILTER.OPERATOR_LABELS.is_present',
  is_not_present: 'FILTER.OPERATOR_LABELS.is_not_present',
  contains: 'FILTER.OPERATOR_LABELS.contains',
  does_not_contain: 'FILTER.OPERATOR_LABELS.does_not_contain',
  is_greater_than: 'FILTER.OPERATOR_LABELS.is_greater_than',
  is_less_than: 'FILTER.OPERATOR_LABELS.is_less_than',
};

const operatorOptions = computed(() =>
  VARIABLE_CONDITION_OPERATORS.map(({ value }) => ({
    value,
    label: t(OPERATOR_LABELS[value]),
  }))
);

// An operator that needs no value hides the value input, matching the deal condition row.
const NO_VALUE_OPERATORS = ['is_present', 'is_not_present'];
const needsValue = computed(
  () => !NO_VALUE_OPERATORS.includes(condition.value.filter_operator)
);

const update = changes => {
  condition.value = { ...condition.value, ...changes };
};

const queryOperatorOptions = computed(() => [
  { value: 'and', label: t('FILTER.QUERY_DROPDOWN_LABELS.AND') },
  { value: 'or', label: t('FILTER.QUERY_DROPDOWN_LABELS.OR') },
]);
</script>

<template>
  <li class="list-none">
    <div class="flex flex-wrap items-end gap-2">
      <Select
        v-if="showQueryOperator"
        :model-value="condition.query_operator"
        :options="queryOperatorOptions"
        class="w-20"
        @update:model-value="update({ query_operator: $event })"
      />
      <Input
        :model-value="condition.attribute_key"
        :label="showQueryOperator ? '' : $t('CRM.AUTOMATIONS.IF.VARIABLE')"
        :placeholder="$t('CRM.AUTOMATIONS.IF.VARIABLE_PLACEHOLDER')"
        class="flex-1 min-w-40"
        @update:model-value="update({ attribute_key: $event })"
      />
      <Select
        :model-value="condition.filter_operator"
        :options="operatorOptions"
        class="w-44"
        @update:model-value="update({ filter_operator: $event })"
      />
      <Input
        v-if="needsValue"
        :model-value="condition.values"
        :label="showQueryOperator ? '' : $t('CRM.AUTOMATIONS.IF.VALUE')"
        :placeholder="$t('CRM.AUTOMATIONS.IF.VALUE_PLACEHOLDER')"
        class="flex-1 min-w-40"
        @update:model-value="update({ values: $event })"
      />
      <Button
        icon="i-lucide-trash-2"
        ruby
        xs
        faded
        class="self-end mb-0.5"
        :aria-label="$t('CRM.AUTOMATIONS.STEPS.REMOVE')"
        @click="emit('remove')"
      />
    </div>
  </li>
</template>
