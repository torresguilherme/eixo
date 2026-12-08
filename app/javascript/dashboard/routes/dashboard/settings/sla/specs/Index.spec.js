import { shallowMount } from '@vue/test-utils';
import Index from '../Index.vue';
import SLAPaywallEnterprise from '../SLAPaywallEnterprise.vue';
import { BaseTable } from 'dashboard/components-next/table';

let featureEnabled = true;

const getters = {
  'globalConfig/isOnChatwootCloud': false,
  'sla/getSLA': [],
  getCurrentUser: { type: 'Administrator' },
  getCurrentAccountId: 1,
  'sla/getUIFlags': { isFetching: false, isUpdating: false },
  // The page calls the mapped getter as a function, so it has to be one.
  'accounts/isFeatureEnabledonAccount': () => featureEnabled,
};

// The page decides between the table and the paywall from the `sla` feature flag on the
// account, so the regression we care about is that the flag alone flips the whole screen.
vi.mock('vuex', async importOriginal => {
  const actual = await importOriginal();
  return {
    ...actual,
    mapGetters: mapping =>
      Object.fromEntries(
        Object.keys(mapping).map(key => [key, () => getters[mapping[key]]])
      ),
  };
});

vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));

const mountComponent = () =>
  shallowMount(Index, {
    global: {
      mocks: {
        $t: key => key,
        $router: { push: vi.fn() },
        $store: {
          dispatch: vi.fn(),
          getters: {
            'accounts/isFeatureEnabledonAccount': () => featureEnabled,
          },
        },
      },
      stubs: {
        SettingsLayout: {
          template: '<div><slot name="header" /><slot name="body" /></div>',
        },
        BaseSettingsHeader: {
          template: '<div><slot name="actions" /><slot name="count" /></div>',
        },
        AddSLA: true,
        BaseTable: true,
        BaseTableRow: true,
        BaseTableCell: true,
        WootLabel: true,
        Icon: true,
        NextButton: true,
        'woot-delete-modal': true,
        SLAPaywallEnterprise: false,
      },
      directives: { tooltip: {}, 'tooltip.left': {} },
    },
  });

describe('SLA Index', () => {
  beforeEach(() => {
    featureEnabled = true;
  });

  it('renders the list and no paywall when the sla feature is enabled', () => {
    const wrapper = mountComponent();

    expect(wrapper.findComponent(SLAPaywallEnterprise).exists()).toBe(false);
    expect(wrapper.findComponent(BaseTable).exists()).toBe(true);
  });

  it('renders the paywall and hides the list when the sla feature is disabled', () => {
    featureEnabled = false;
    const wrapper = mountComponent();

    expect(wrapper.findComponent(SLAPaywallEnterprise).exists()).toBe(true);
    expect(wrapper.findComponent(BaseTable).exists()).toBe(false);
  });
});
