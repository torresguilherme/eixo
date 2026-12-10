import { shallowMount } from '@vue/test-utils';
import { createStore } from 'vuex';
import { useAccount } from 'dashboard/composables/useAccount';
import AgentsIndex from '../Index.vue';

vi.mock('dashboard/composables/useAccount');
vi.mock('dashboard/composables/useOpenNewFromQuery', () => ({
  OPEN_NEW_QUERY_KEY: 'new',
  useOpenNewFromQuery: vi.fn(),
}));
vi.mock('dashboard/modules/command-bar/composables/usePageCommands', () => ({
  usePageCommands: vi.fn(),
  recordCommands: vi.fn(() => []),
}));
vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));

const mountWithCustomRoles = enabled => {
  useAccount.mockReturnValue({ isCloudFeatureEnabled: () => enabled });
  const store = createStore({
    getters: {
      'agents/getAgents': () => [],
      'agents/getUIFlags': () => ({}),
      'customRole/getCustomRoles': () => [],
      getCurrentUserID: () => 1,
    },
  });
  store.dispatch = vi.fn();
  shallowMount(AgentsIndex, {
    global: { plugins: [store], mocks: { $t: key => key } },
  });
  return store.dispatch;
};

describe('Agents settings page', () => {
  it('does not ask for custom roles when the feature is off', () => {
    const dispatch = mountWithCustomRoles(false);

    expect(dispatch).toHaveBeenCalledWith('agents/get');
    expect(dispatch).not.toHaveBeenCalledWith('customRole/getCustomRole');
  });

  it('loads custom roles when the feature is on', () => {
    expect(mountWithCustomRoles(true)).toHaveBeenCalledWith(
      'customRole/getCustomRole'
    );
  });
});
