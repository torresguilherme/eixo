import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import FlowMessageStep from '../FlowMessageStep.vue';

const mountStep = (payload, isAsk = false) => {
  withFullI18n('en');
  return mount(FlowMessageStep, {
    props: {
      isAsk,
      modelValue: { stepKey: 'k', kind: isAsk ? 'ask' : 'message', payload },
      'onUpdate:modelValue': () => {},
    },
  });
};

describe('FlowMessageStep', () => {
  it('edits a text message without showing the capture target', () => {
    const wrapper = mountStep({
      content: 'Hi',
      content_type: 'text',
      items: [],
    });

    expect(wrapper.text()).toContain('Message type');
    expect(wrapper.text()).not.toContain('Save the answer in');
  });

  it('shows option rows for an interactive message', () => {
    const wrapper = mountStep({
      content: 'Pick',
      content_type: 'input_select',
      items: [{ title: 'A', value: 'a' }],
    });

    expect(wrapper.text()).toContain('Add option');
    const inputs = wrapper.findAll('input');
    expect(inputs.some(input => input.element.value === 'A')).toBe(true);
  });

  it('shows the capture target for an ask step', () => {
    const wrapper = mountStep(
      {
        content: 'Budget?',
        content_type: 'text',
        items: [],
        target: { scope: 'variable', name: 'budget' },
      },
      true
    );

    expect(wrapper.text()).toContain('Save the answer in');
    expect(wrapper.text()).toContain('A flow variable');
  });
});
