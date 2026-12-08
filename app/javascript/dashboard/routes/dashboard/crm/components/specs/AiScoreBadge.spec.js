import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import AiScoreBadge from '../AiScoreBadge.vue';

withFullI18n();

describe('AiScoreBadge', () => {
  it('renders nothing when there is no score', () => {
    const wrapper = mount(AiScoreBadge, {
      props: { score: null, band: null },
    });

    expect(wrapper.text()).toBe('');
  });

  it('renders the score with its band label and band color', () => {
    const wrapper = mount(AiScoreBadge, {
      props: { score: 82, band: 'hot' },
    });

    expect(wrapper.text()).toContain('82');
    expect(wrapper.text()).toContain('Hot');
    expect(wrapper.classes()).toContain('bg-n-teal-2');
  });

  it('renders the score alone when the band is unknown', () => {
    const wrapper = mount(AiScoreBadge, {
      props: { score: 10, band: 'lukewarm' },
    });

    expect(wrapper.text()).toContain('10');
    expect(wrapper.classes()).toContain('bg-n-label-color');
  });
});
