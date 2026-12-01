import { setActivePinia, createPinia } from 'pinia';
import CrmNichesAPI from 'dashboard/api/crm/niches';
import { useCrmNichesStore } from '../niches';

vi.mock('dashboard/api/crm/niches', () => ({
  default: { get: vi.fn(), apply: vi.fn() },
}));

describe('crm niches store', () => {
  let store;

  beforeEach(() => {
    setActivePinia(createPinia());
    store = useCrmNichesStore();
  });

  it('loads the niche catalog and the current niche', async () => {
    CrmNichesAPI.get.mockResolvedValue({
      data: {
        payload: [
          { key: 'healthcare', label: 'Saúde' },
          { key: 'ecommerce', label: 'E-commerce' },
        ],
        meta: { current_niche: 'ecommerce' },
      },
    });

    await store.get();

    expect(store.getNiches).toHaveLength(2);
    expect(store.getCurrentNiche).toBe('ecommerce');
    expect(store.getCurrentNicheRecord).toEqual({
      key: 'ecommerce',
      label: 'E-commerce',
    });
    expect(store.getUIFlags.fetchingList).toBe(false);
  });

  it('returns a null record when no niche is selected', async () => {
    CrmNichesAPI.get.mockResolvedValue({
      data: { payload: [{ key: 'education', label: 'Educação' }] },
    });

    await store.get();

    expect(store.getCurrentNiche).toBeNull();
    expect(store.getCurrentNicheRecord).toBeNull();
  });

  it('only loads once through ensureLoaded', async () => {
    CrmNichesAPI.get.mockResolvedValue({
      data: { payload: [{ key: 'other', label: 'Outro' }] },
    });

    await store.ensureLoaded();
    await store.ensureLoaded();

    expect(CrmNichesAPI.get).toHaveBeenCalledTimes(1);
  });

  it('applies a niche and stores it as the current one', async () => {
    CrmNichesAPI.apply.mockResolvedValue({
      data: { payload: { key: 'technology' } },
    });

    await store.apply('technology');

    expect(CrmNichesAPI.apply).toHaveBeenCalledWith('technology');
    expect(store.getCurrentNiche).toBe('technology');
    expect(store.getUIFlags.applying).toBe(false);
  });

  it('keeps the requested key as current when the payload omits it', async () => {
    CrmNichesAPI.apply.mockResolvedValue({ data: {} });

    await store.apply('legal');

    expect(store.getCurrentNiche).toBe('legal');
  });

  it('clears the applying flag when the request fails', async () => {
    CrmNichesAPI.apply.mockRejectedValue(new Error('boom'));

    await expect(store.apply('fitness')).rejects.toThrow('boom');
    expect(store.getUIFlags.applying).toBe(false);
  });
});
