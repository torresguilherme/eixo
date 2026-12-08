import { shallowMount } from '@vue/test-utils';
import Index from '../Index.vue';
import { BaseTable } from 'dashboard/components-next/table';

let records = [];
let ipAddressVisible = true;

vi.mock('vue-i18n', () => ({
  useI18n: () => ({ t: key => key }),
}));

vi.mock('vue-router', async importOriginal => {
  const actual = await importOriginal();
  return {
    ...actual,
    useRoute: () => ({ name: 'auditlogs_list', query: {} }),
    useRouter: () => ({ push: vi.fn() }),
  };
});

vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));

vi.mock('dashboard/composables/store', () => ({
  useStoreGetters: () => ({
    'auditlogs/getAuditLogs': { value: records },
    'auditlogs/getUIFlags': { value: { fetchingList: false } },
    'auditlogs/getMeta': {
      value: { currentPage: 1, totalEntries: 0, perPage: 25 },
    },
    'agents/getAgents': { value: [] },
    'accounts/isFeatureEnabledonAccount': { value: () => ipAddressVisible },
    getCurrentAccountId: { value: 1 },
  }),
  useStore: () => ({ dispatch: vi.fn() }),
}));

const mountComponent = () =>
  shallowMount(Index, {
    global: {
      stubs: {
        SettingsLayout: {
          template: '<div><slot name="header" /><slot name="body" /></div>',
        },
        BaseSettingsHeader: {
          template: '<div><slot name="tabs" /><slot name="actions" /></div>',
        },
        AuditLogFilters: true,
        BaseTableRow: true,
        BaseTableCell: true,
        PaginationFooter: true,
        Button: true,
      },
    },
  });

const tableHeaders = wrapper =>
  wrapper.findComponent(BaseTable).props('headers');

describe('Audit Logs Index', () => {
  beforeEach(() => {
    records = [];
    ipAddressVisible = true;
  });

  it('shows the raw IP address column when the audit_log_ip_address feature is on', () => {
    const wrapper = mountComponent();

    expect(tableHeaders(wrapper)).toContain(
      'AUDIT_LOGS.LIST.TABLE_HEADER.IP_ADDRESS'
    );
    expect(tableHeaders(wrapper)).not.toContain(
      'AUDIT_LOGS.LIST.TABLE_HEADER.LOCATION'
    );
  });

  it('falls back to the location column when the audit_log_ip_address feature is off', () => {
    ipAddressVisible = false;
    const wrapper = mountComponent();

    expect(tableHeaders(wrapper)).toContain(
      'AUDIT_LOGS.LIST.TABLE_HEADER.LOCATION'
    );
    expect(tableHeaders(wrapper)).not.toContain(
      'AUDIT_LOGS.LIST.TABLE_HEADER.IP_ADDRESS'
    );
  });
});
