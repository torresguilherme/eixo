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

const mountPage = (enabled, agents = []) => {
  useAccount.mockReturnValue({ isCloudFeatureEnabled: () => enabled });
  const store = createStore({
    getters: {
      'agents/getAgents': () => agents,
      'agents/getUIFlags': () => ({}),
      'customRole/getCustomRoles': () => [],
      getCurrentUserID: () => 1,
    },
  });
  store.dispatch = vi.fn();
  const wrapper = shallowMount(AgentsIndex, {
    global: {
      plugins: [store],
      mocks: { $t: key => key },
      stubs: {
        SettingsLayout: { template: '<div><slot name="body" /></div>' },
      },
    },
  });
  return { dispatch: store.dispatch, wrapper };
};

describe('Agents settings page', () => {
  it('does not ask for custom roles when the feature is off', () => {
    const { dispatch } = mountPage(false);

    expect(dispatch).toHaveBeenCalledWith('agents/get');
    expect(dispatch).not.toHaveBeenCalledWith('customRole/getCustomRole');
  });

  it('loads custom roles when the feature is on', () => {
    expect(mountPage(true).dispatch).toHaveBeenCalledWith(
      'customRole/getCustomRole'
    );
  });

  it('shows which people can open the Finance area', () => {
    const { wrapper } = mountPage(false, [
      { id: 2, email: 'a@x.test', role: 'agent', finance_permissions: [] },
      {
        id: 3,
        email: 'b@x.test',
        role: 'agent',
        finance_permissions: ['finance_view'],
      },
    ]);

    expect(
      wrapper.text().match(/AGENT_MGMT\.LIST\.FINANCE_ACCESS/g)
    ).toHaveLength(1);
  });
});
