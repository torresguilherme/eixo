import { h } from 'vue';
import { AUTOMATIONS } from 'dashboard/routes/dashboard/settings/automation/constants';
import { getAttributeIcon } from 'dashboard/components-next/filter/helper/filterAttributeIcons';

// The input type names the settings automation form uses, mapped to the ones the shared
// ConditionRow understands. Copied from AutomationRuleForm so the flow if editor renders
// the same controls without sharing a component.
const INPUT_TYPE_MAP = {
  multi_select: 'multiSelect',
  search_select: 'searchSelect',
  plain_text: 'plainText',
  long_text: 'longText',
  multi_text: 'multiText',
  date: 'date',
};

// An if step branches on the deal conditions, the same set the deal trigger exposes. This
// builds the filterTypes the ConditionRow consumes for those attributes, so the flow if
// editor and the settings automation form agree on how a deal condition looks.
export const buildDealFilterTypes = ({
  t,
  operators,
  getConditionDropdownValues,
}) => {
  const dealConditions = AUTOMATIONS.deal_created.conditions;

  return dealConditions.map(attr => {
    const options = getConditionDropdownValues(attr.key) || [];

    const filterOperators = (attr.filterOperators || []).map(op => {
      const enriched = operators.value[op.value];
      if (enriched) return enriched;
      return {
        value: op.value,
        label: t(`FILTER.OPERATOR_LABELS.${op.value}`),
        hasInput: true,
        inputOverride: null,
        icon: h('span', { class: 'i-ph-equals-bold !text-n-blue-11' }),
      };
    });

    return {
      attributeKey: attr.key,
      value: attr.key,
      attributeName: attr.name,
      label: t(`AUTOMATION.ATTRIBUTES.${attr.name}`),
      icon: getAttributeIcon({ attributeKey: attr.key }),
      inputType: INPUT_TYPE_MAP[attr.inputType] || 'plainText',
      options,
      filterOperators,
      dataType: 'text',
      attributeModel: 'standard',
    };
  });
};

// A fresh deal condition for an if step. The ConditionRow edits attributeKey/filterOperator/
// values/queryOperator in place, so a blank row is enough to start.
export const buildDealCondition = () => ({
  attribute_key: 'deal_value',
  filter_operator: 'equal_to',
  values: '',
  query_operator: 'and',
});

// The operators a branch on a captured value offers. They match the evaluator's operator
// set, so the editor never offers a comparison the runtime cannot score.
export const VARIABLE_CONDITION_OPERATORS = [
  { value: 'equal_to' },
  { value: 'not_equal_to' },
  { value: 'is_present' },
  { value: 'is_not_present' },
  { value: 'contains' },
  { value: 'does_not_contain' },
  { value: 'is_greater_than' },
  { value: 'is_less_than' },
];

// A fresh condition on a captured value: it names a run variable (usually the target of an
// earlier ask) instead of a deal field.
export const buildVariableCondition = () => ({
  attribute_key: '',
  filter_operator: 'equal_to',
  values: '',
  query_operator: 'and',
});
