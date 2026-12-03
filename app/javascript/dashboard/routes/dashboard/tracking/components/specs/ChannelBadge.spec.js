import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import ChannelBadge from '../ChannelBadge.vue';

withFullI18n();

describe('ChannelBadge', () => {
  it.each([
    ['google_ads', 'Google Ads', 'bg-n-amber-2'],
    ['google_organic', 'Google (organic)', 'bg-n-blue-2'],
    ['instagram', 'Instagram', 'bg-n-ruby-2'],
    ['facebook', 'Facebook', 'bg-n-iris-2'],
    ['referral', 'Referral', 'bg-n-teal-2'],
    ['site', 'Website', 'bg-n-iris-2'],
  ])(
    'renders the %s channel with its label and color',
    (channel, label, colorClass) => {
      const wrapper = mount(ChannelBadge, { props: { channel } });

      expect(wrapper.text()).toContain(label);
      expect(wrapper.classes()).toContain(colorClass);
    }
  );

  it('falls back to the other channel for an unknown value', () => {
    const wrapper = mount(ChannelBadge, { props: { channel: 'something' } });

    expect(wrapper.text()).toContain('Other');
    expect(wrapper.classes()).toContain('bg-n-label-color');
  });
});
