import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import FlowIfStep from '../FlowIfStep.vue';

const mountStep = payload => {
  withFullI18n('en');
  return mount(FlowIfStep, {
    props: {
      actionTypes: [],
      actionDropdownValues: () => [],
      getConditionDropdownValues: () => [],
      modelValue: { stepKey: 'k', kind: 'if', label: '', payload },
      'onUpdate:modelValue': () => {},
    },
  });
};

describe('FlowIfStep', () => {
  it('defaults to branching on a deal field', () => {
    const wrapper = mountStep({
      conditions: [
        {
          attribute_key: 'deal_value',
          filter_operator: 'equal_to',
          values: '',
          query_operator: 'and',
        },
      ],
      then: [],
      else: [],
    });

    expect(wrapper.text()).toContain('Branch by');
    expect(wrapper.text()).toContain('Deal field');
  });

  it('renders the variable row when the source is a captured answer', () => {
    const wrapper = mountStep({
      condition_source: 'variable',
      conditions: [
        {
          attribute_key: 'orcamento',
          filter_operator: 'equal_to',
          values: 'alto',
          query_operator: 'and',
        },
      ],
      then: [],
      else: [],
    });

    expect(wrapper.text()).toContain('Captured answer');
    expect(wrapper.text()).toContain('Variable');
    const inputs = wrapper.findAll('input');
    expect(inputs.some(input => input.element.value === 'orcamento')).toBe(
      true
    );
  });

  it('resets the conditions when the source changes', async () => {
    const wrapper = mountStep({
      conditions: [
        {
          attribute_key: 'deal_value',
          filter_operator: 'equal_to',
          values: '',
          query_operator: 'and',
        },
      ],
      then: [],
      else: [],
    });

    const sourceSelect = wrapper
      .findAllComponents({ name: 'Select' })
      .find(component =>
        (component.props('options') || []).some(
          option => option.value === 'variable'
        )
      );
    sourceSelect.vm.$emit('update:modelValue', 'variable');
    await wrapper.vm.$nextTick();

    const emitted = wrapper.emitted('update:modelValue');
    const last = emitted[emitted.length - 1][0];
    expect(last.payload.condition_source).toBe('variable');
    expect(last.payload.conditions[0].attribute_key).toBe('');
  });
});
