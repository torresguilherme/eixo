import { mount } from '@vue/test-utils';
import AutomationActionInput from '../AutomationActionInput.vue';

const actionTypes = [
  {
    key: 'add_label',
    label: 'Add label',
    inputType: 'search_select',
  },
];

const mountInput = modelValue =>
  mount(AutomationActionInput, {
    props: {
      modelValue,
      actionTypes,
      dropdownValues: [],
    },
  });

describe('AutomationActionInput', () => {
  it('resolves the input type for a known action', () => {
    const wrapper = mountInput({ action_name: 'add_label' });

    expect(wrapper.vm.inputType).toBe('search_select');
  });

  it('does not throw when a fresh action has no name yet', () => {
    const wrapper = mountInput({ action_name: '' });

    expect(() => wrapper.vm.inputType).not.toThrow();
    expect(wrapper.vm.inputType).toBeUndefined();
  });

  it('does not throw when the action name is unknown', () => {
    const wrapper = mountInput({ action_name: 'does_not_exist' });

    expect(wrapper.vm.inputType).toBeUndefined();
  });
});
