import { mount } from '@vue/test-utils';
import { ref } from 'vue';
import { useRouter } from 'vue-router';
import { useMapGetter, useStore } from 'dashboard/composables/store';
import { useAccount } from 'dashboard/composables/useAccount';
import { withFullI18n } from 'test-i18n';
import ChannelList from '../ChannelList.vue';

vi.mock('vue-router');
vi.mock('dashboard/composables/store');
vi.mock('dashboard/composables/useAccount');

const i18n = withFullI18n();

const mountChannelList = () => {
  useMapGetter.mockImplementation(key => {
    if (key === 'globalConfig/get') {
      return ref({ apiChannelName: 'API' });
    }
    return ref(null);
  });
  useStore.mockReturnValue({ dispatch: vi.fn() });
  useAccount.mockReturnValue({
    accountId: ref(1),
    currentAccount: ref({ features: {} }),
    isOnChatwootCloud: ref(false),
  });
  return mount(ChannelList, {
    global: { stubs: { ChannelItem: true, ConnectedChannelsSection: true } },
  });
};

const channelProp = (wrapper, key, prop) =>
  wrapper
    .findAllComponents({ name: 'ChannelItem' })
    .find(item => item.props('channel').key === key)
    .props('channel')[prop];

// The channel cards carry a hint resolved through i18n. It used to be captured
// in a module-level constant, which froze the label to whatever locale the
// module first loaded in; resolving it inside the computed keeps it in sync
// with the active locale.
describe('ChannelList', () => {
  beforeEach(() => {
    useRouter.mockReturnValue({ push: vi.fn() });
    i18n.global.locale.value = 'en';
  });

  it('labels one-click channels with the locale hint and a positive tone', () => {
    const wrapper = mountChannelList();

    expect(channelProp(wrapper, 'website', 'hint')).toBe(
      'Connect in one click'
    );
    expect(channelProp(wrapper, 'website', 'hintTone')).toBe('positive');
  });

  it('marks channels that need external setup with a neutral tone', () => {
    const wrapper = mountChannelList();

    expect(channelProp(wrapper, 'line', 'hint')).toBe('Needs setup');
    expect(channelProp(wrapper, 'line', 'hintTone')).toBe('neutral');
  });

  it('follows the active locale instead of freezing the label at import time', async () => {
    const wrapper = mountChannelList();
    i18n.global.locale.value = 'pt_BR';
    await wrapper.vm.$nextTick();

    expect(channelProp(wrapper, 'website', 'hint')).toBe(
      'Conecta em um clique'
    );
  });
});
