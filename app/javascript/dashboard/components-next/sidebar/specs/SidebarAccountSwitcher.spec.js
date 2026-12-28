import { mount } from '@vue/test-utils';
import { nextTick } from 'vue';
import { createStore } from 'vuex';
import { useRoute } from 'vue-router';
import SidebarAccountSwitcher from '../SidebarAccountSwitcher.vue';

vi.mock('vue-router', () => ({ useRoute: vi.fn() }));
vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));

describe('SidebarAccountSwitcher', () => {
  it('updates and reorders the renamed account while keeping the other memberships', async () => {
    useRoute.mockReturnValue({ params: { accountId: '1' } });
    const store = createStore({
      state: {
        memberships: [
          { id: 1, name: 'Atendimento', role: 'administrator' },
          { id: 2, name: 'Comercial', role: 'agent' },
        ],
        loadedAccount: { id: 1, name: 'Atendimento' },
      },
      getters: {
        getCurrentUser: state => ({ accounts: state.memberships }),
        getUserAccounts: state => state.memberships,
        'accounts/getAccount': state => id =>
          id === state.loadedAccount.id ? state.loadedAccount : {},
        'globalConfig/get': () => ({}),
      },
      mutations: {
        renameAccount: (state, name) => {
          state.loadedAccount.name = name;
        },
      },
    });
    const wrapper = mount(SidebarAccountSwitcher, {
      global: {
        plugins: [store],
        stubs: {
          DropdownContainer: {
            template: '<slot name="trigger" :is-open="true" /><slot />',
          },
          DropdownBody: { template: '<slot />' },
          DropdownSection: { template: '<slot />' },
          DropdownItem: { template: '<div><slot name="label" /></div>' },
          Icon: true,
        },
      },
    });

    expect(
      wrapper.findAll('[id^="account-"]').map(item => item.attributes('id'))
    ).toEqual(['account-1', 'account-2']);

    store.commit('renameAccount', 'Suporte');
    await nextTick();

    expect(wrapper.get('#sidebar-account-switcher').text()).toBe('Suporte');
    expect(wrapper.get('#account-1').text()).toContain('Suporte');
    expect(wrapper.get('#account-1').text()).toContain('administrator');
    expect(wrapper.get('#account-2').text()).toContain('Comercial');
    expect(
      wrapper.findAll('[id^="account-"]').map(item => item.attributes('id'))
    ).toEqual(['account-2', 'account-1']);
  });
});
