import { setActivePinia, createPinia } from 'pinia';
import CrmDealLossReasonsAPI from 'dashboard/api/crm/dealLossReasons';
import { useCrmDealLossReasonsStore } from '../dealLossReasons';

vi.mock('dashboard/api/crm/dealLossReasons', () => ({
  default: { get: vi.fn() },
}));

vi.mock('dashboard/store/utils/api', () => ({
  throwErrorMessage: vi.fn(error => {
    throw new Error(
      error?.response?.data?.message || error?.message || 'error'
    );
  }),
}));

describe('crm deal loss reasons store', () => {
  let store;

  beforeEach(() => {
    setActivePinia(createPinia());
    store = useCrmDealLossReasonsStore();
  });

  it('loads and camelizes the loss reasons', async () => {
    CrmDealLossReasonsAPI.get.mockResolvedValue({
      data: { payload: [{ id: 1, name: 'Budget' }] },
    });

    await store.get();

    expect(store.getLossReasons).toEqual([{ id: 1, name: 'Budget' }]);
    expect(store.getLossReasonById(1)).toEqual({ id: 1, name: 'Budget' });
    expect(store.getUIFlags.fetchingList).toBe(false);
  });

  it('only loads once through ensureLoaded', async () => {
    CrmDealLossReasonsAPI.get.mockResolvedValue({
      data: { payload: [{ id: 1, name: 'Budget' }] },
    });

    await store.ensureLoaded();
    await store.ensureLoaded();

    expect(CrmDealLossReasonsAPI.get).toHaveBeenCalledTimes(1);
  });
});
