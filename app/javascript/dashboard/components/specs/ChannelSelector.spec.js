import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import ChannelSelector from '../ChannelSelector.vue';

withFullI18n();

const mountSelector = (props = {}) =>
  mount(ChannelSelector, {
    props: { title: 'WhatsApp', icon: 'i-woot-whatsapp', ...props },
  });

describe('ChannelSelector', () => {
  it('renders the title and description', () => {
    const wrapper = mountSelector({ description: 'Support on WhatsApp' });

    expect(wrapper.text()).toContain('WhatsApp');
    expect(wrapper.text()).toContain('Support on WhatsApp');
  });

  it('omits the hint badge when no hint is given', () => {
    const wrapper = mountSelector();

    expect(wrapper.text()).not.toContain('Connect in one click');
  });

  it('renders the effort hint when provided', () => {
    const wrapper = mountSelector({
      hint: 'Connect in one click',
      hintTone: 'positive',
    });

    expect(wrapper.text()).toContain('Connect in one click');
  });
});
