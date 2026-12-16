import { mount } from '@vue/test-utils';
import AutocompleteInput from '../AutocompleteInput.vue';

const MODELS = [
  'anthropic/claude-sonnet-5-5',
  'openai/gpt-4.1-mini',
  { value: 'google/gemini-2.5-pro', label: 'Gemini 2.5 Pro', hint: 'Google' },
];

const mountInput = (props = {}) =>
  mount(AutocompleteInput, {
    props: { suggestions: MODELS, ...props },
    attachTo: document.body,
  });

describe('AutocompleteInput', () => {
  it('finds suggestions by any words, ignoring order and accents', async () => {
    const wrapper = mountInput({ modelValue: 'sonnet claude' });
    await wrapper.find('input').trigger('focus');
    const options = wrapper.findAll('[role="option"]');
    expect(options.map(option => option.text())).toEqual([
      'anthropic/claude-sonnet-5-5',
    ]);
  });

  it('matches the label and hint of object suggestions', async () => {
    const wrapper = mountInput({ modelValue: 'google' });
    await wrapper.find('input').trigger('focus');
    expect(wrapper.text()).toContain('Gemini 2.5 Pro');
  });

  it('keeps free text and picks a suggestion with the keyboard', async () => {
    const wrapper = mountInput({ modelValue: 'gpt' });
    const input = wrapper.find('input');
    await input.trigger('focus');
    await input.trigger('keydown', { key: 'ArrowDown' });
    await input.trigger('keydown', { key: 'Enter' });
    expect(wrapper.emitted('update:modelValue').at(-1)).toEqual([
      'openai/gpt-4.1-mini',
    ]);

    await input.setValue('meu-modelo-proprio');
    expect(wrapper.emitted('update:modelValue').at(-1)).toEqual([
      'meu-modelo-proprio',
    ]);
  });

  it('picks with the mouse', async () => {
    const wrapper = mountInput({ modelValue: '' });
    await wrapper.find('input').trigger('focus');
    await wrapper.findAll('[role="option"]')[2].trigger('mousedown');
    expect(wrapper.emitted('select')[0][0].value).toBe('google/gemini-2.5-pro');
  });
});
