import { mount, flushPromises } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import CrmDealStageChangesAPI from 'dashboard/api/crm/dealStageChanges';
import HistoryTab from '../deal-detail/HistoryTab.vue';

withFullI18n();

vi.mock('dashboard/api/crm/dealStageChanges', () => ({
  default: { get: vi.fn() },
}));

const deal = { id: 7, status: 'open' };

const mountTab = () =>
  mount(HistoryTab, {
    props: { deal },
    global: { stubs: { DealStatusBadge: true } },
  });

describe('HistoryTab', () => {
  beforeEach(() => vi.clearAllMocks());

  it('renders the stage change timeline returned by the API', async () => {
    CrmDealStageChangesAPI.get.mockResolvedValue({
      data: {
        payload: [
          {
            id: 1,
            from_status: 'open',
            to_status: 'won',
            from_stage_name: 'Qualify',
            to_stage_name: 'Won',
            changed_by_name: 'Jane',
            changed_at: 1704067200,
          },
        ],
      },
    });

    const wrapper = mountTab();
    await flushPromises();

    expect(CrmDealStageChangesAPI.get).toHaveBeenCalledWith(7);
    expect(wrapper.text()).toContain('Deal won');
    expect(wrapper.text()).toContain('Qualify → Won');
    expect(wrapper.text()).toContain('Jane');
  });

  it('shows the empty state when there is no history', async () => {
    CrmDealStageChangesAPI.get.mockResolvedValue({ data: { payload: [] } });

    const wrapper = mountTab();
    await flushPromises();

    expect(wrapper.text()).toContain('No activity recorded');
  });
});
