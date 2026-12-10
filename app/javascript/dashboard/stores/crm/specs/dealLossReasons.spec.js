import { setActivePinia, createPinia } from 'pinia';
import CrmDealLossReasonsAPI from 'dashboard/api/crm/dealLossReasons';
import { useCrmDealLossReasonsStore } from '../dealLossReasons';

vi.mock('dashboard/api/crm/dealLossReasons', () => ({
  default: { get: vi.fn(), create: vi.fn(), update: vi.fn(), delete: vi.fn() },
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

  it('creates a reason and keeps the list ordered by position', async () => {
    store.records = [{ id: 1, name: 'Budget', position: 2 }];
    CrmDealLossReasonsAPI.create.mockResolvedValue({
      data: { payload: { id: 2, name: 'Price', position: 0 } },
    });

    await store.save({ name: 'Price', position: 0 });

    expect(CrmDealLossReasonsAPI.create).toHaveBeenCalledWith({
      deal_loss_reason: { name: 'Price', position: 0 },
    });
    expect(store.getLossReasons.map(reason => reason.id)).toEqual([2, 1]);
    expect(store.getUIFlags.savingItem).toBe(false);
  });

  it('renames an existing reason in place', async () => {
    store.records = [{ id: 1, name: 'Budget', position: 0 }];
    CrmDealLossReasonsAPI.update.mockResolvedValue({
      data: { payload: { id: 1, name: 'No budget', position: 0 } },
    });

    await store.save({ id: 1, name: 'No budget', position: 0 });

    expect(CrmDealLossReasonsAPI.update).toHaveBeenCalledWith(1, {
      deal_loss_reason: { name: 'No budget', position: 0 },
    });
    expect(store.getLossReasons).toEqual([
      { id: 1, name: 'No budget', position: 0 },
    ]);
  });

  it('removes a deleted reason and keeps it when the API refuses', async () => {
    store.records = [
      { id: 1, name: 'Budget', position: 0 },
      { id: 2, name: 'Price', position: 1 },
    ];
    CrmDealLossReasonsAPI.delete.mockResolvedValueOnce({});

    await store.delete(1);
    expect(store.getLossReasons.map(reason => reason.id)).toEqual([2]);

    CrmDealLossReasonsAPI.delete.mockRejectedValueOnce({
      response: { data: { message: 'in use' } },
    });
    await expect(store.delete(2)).rejects.toThrow('in use');
    expect(store.getLossReasons.map(reason => reason.id)).toEqual([2]);
  });
});
