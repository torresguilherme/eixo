import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import ChannelSetupGuide from '../channels/ChannelSetupGuide.vue';

const i18n = withFullI18n();

const mountGuide = (props = {}) =>
  mount(ChannelSetupGuide, {
    props: {
      namespace: 'INBOX_MGMT.ADD.TELEGRAM_CHANNEL.GUIDE',
      stepCount: 3,
      ...props,
    },
  });

describe('ChannelSetupGuide', () => {
  beforeEach(() => {
    i18n.global.locale.value = 'en';
  });

  it('renders the guide title, description and numbered steps', () => {
    const wrapper = mountGuide();

    expect(wrapper.text()).toContain('Before you connect');
    expect(wrapper.findAll('li')).toHaveLength(3);
    expect(wrapper.text()).toContain('@BotFather');
  });

  it('renders the number of steps asked for', () => {
    const wrapper = mountGuide({
      namespace: 'INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.GUIDE',
      stepCount: 4,
    });

    expect(wrapper.findAll('li')).toHaveLength(4);
    expect(wrapper.text()).toContain('Evolution API');
  });

  it('shows an external link only when both a label and href are given', () => {
    const withoutLink = mountGuide();
    expect(withoutLink.find('a').exists()).toBe(false);

    const withLink = mountGuide({
      linkLabel: 'How to create a Telegram bot',
      linkHref: 'https://core.telegram.org/bots',
    });
    const link = withLink.find('a');
    expect(link.exists()).toBe(true);
    expect(link.attributes('href')).toBe('https://core.telegram.org/bots');
    expect(link.attributes('target')).toBe('_blank');
  });

  it('follows the active locale instead of freezing at import time', async () => {
    const wrapper = mountGuide();
    i18n.global.locale.value = 'pt_BR';
    await wrapper.vm.$nextTick();

    expect(wrapper.text()).toContain('Antes de conectar');
    expect(wrapper.text()).toContain('BotFather');
  });
});
