import { mount } from '@vue/test-utils';
import MetricCard from '../MetricCard.vue';

describe('MetricCard', () => {
  it('renders the label, value and helper', () => {
    const wrapper = mount(MetricCard, {
      props: {
        label: 'Open value',
        value: '$1,000',
        helper: '3 deals',
        tone: 'positive',
      },
    });

    expect(wrapper.text()).toContain('Open value');
    expect(wrapper.text()).toContain('$1,000');
    expect(wrapper.text()).toContain('3 deals');
    expect(wrapper.find('.text-n-teal-11').exists()).toBe(true);
  });

  it('omits the helper when none is provided', () => {
    const wrapper = mount(MetricCard, {
      props: { label: 'Win rate', value: '50%' },
    });

    expect(wrapper.text()).toBe('Win rate50%');
    expect(wrapper.find('.text-n-slate-12').exists()).toBe(true);
  });
});
