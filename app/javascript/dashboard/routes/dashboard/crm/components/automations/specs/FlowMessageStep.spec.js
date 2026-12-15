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

  it('shows the optional link field on an interactive option', () => {
    const wrapper = mountStep({
      content: 'Pick',
      content_type: 'input_select',
      items: [{ title: 'Site', value: 'site', uri: 'https://example.com' }],
    });

    expect(wrapper.text()).toContain('Link (optional)');
    const inputs = wrapper.findAll('input');
    expect(
      inputs.some(input => input.element.value === 'https://example.com')
    ).toBe(true);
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

  it('does not show the answer validation on a message step', () => {
    const wrapper = mountStep({
      content: 'Hi',
      content_type: 'text',
      items: [],
    });

    expect(wrapper.text()).not.toContain('Answer validation');
  });

  it('shows the answer validation controls for an ask step', () => {
    const wrapper = mountStep(
      {
        content: 'Email?',
        content_type: 'text',
        items: [],
        target: { scope: 'variable', name: 'email' },
        validation: { type: 'none' },
      },
      true
    );

    expect(wrapper.text()).toContain('Answer validation');
    expect(wrapper.text()).toContain('No validation');
  });

  it('shows the pattern field only when the validation is a regex', () => {
    const regex = mountStep(
      {
        content: 'Code?',
        content_type: 'text',
        items: [],
        target: { scope: 'variable', name: 'code' },
        validation: { type: 'regex', pattern: '' },
      },
      true
    );

    expect(regex.text()).toContain('Pattern (regular expression)');
    expect(regex.text()).not.toContain('Minimum');
  });

  it('shows the min/max fields only when the validation is a range', () => {
    const range = mountStep(
      {
        content: 'Qty?',
        content_type: 'text',
        items: [],
        target: { scope: 'variable', name: 'qty' },
        validation: { type: 'range', min: 1, max: 10 },
      },
      true
    );

    expect(range.text()).toContain('Minimum');
    expect(range.text()).toContain('Maximum');
    expect(range.text()).not.toContain('Pattern (regular expression)');
  });

  it('renders the token hint with literal double braces', () => {
    const wrapper = mountStep({
      content: 'Hi',
      content_type: 'text',
      items: [],
    });

    // The hint lists real tokens, so the message must survive vue-i18n's brace parsing.
    expect(wrapper.text()).toContain('{{contact.name}}');
    expect(wrapper.text()).toContain('{{var.orcamento}}');
  });
});
