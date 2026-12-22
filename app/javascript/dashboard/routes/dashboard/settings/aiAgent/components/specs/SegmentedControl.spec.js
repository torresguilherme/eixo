import { mount } from '@vue/test-utils';
import SegmentedControl from '../SegmentedControl.vue';

const mountControl = (modelValue = 'short') =>
  mount(SegmentedControl, {
    props: {
      modelValue,
      label: 'Length',
      options: ['short', 'medium', 'detailed'],
      optionLabel: key => `label:${key}`,
    },
  });

describe('SegmentedControl', () => {
  it('renders one radio per option with the current one checked', () => {
    const wrapper = mountControl('medium');

    const radios = wrapper.findAll('[role="radio"]');
    expect(radios).toHaveLength(3);
    expect(radios.map(radio => radio.text())).toEqual([
      'label:short',
      'label:medium',
      'label:detailed',
    ]);
    expect(radios[1].attributes('aria-checked')).toBe('true');
    expect(radios[0].attributes('aria-checked')).toBe('false');
  });

  it('updates the model when another option is picked', async () => {
    const wrapper = mountControl('short');

    await wrapper.findAll('[role="radio"]')[2].trigger('click');

    expect(wrapper.emitted('update:modelValue')).toEqual([['detailed']]);
  });

  it('marks the help text when the current value deserves emphasis', () => {
    const wrapper = mount(SegmentedControl, {
      props: {
        modelValue: 'never',
        label: 'Emojis',
        options: ['never', 'moderate'],
        optionLabel: key => key,
        help: 'No emojis at all',
        emphasis: true,
      },
    });

    expect(wrapper.text()).toContain('No emojis at all');
    expect(wrapper.find('.font-medium.text-n-slate-12').exists()).toBe(true);
  });
});
