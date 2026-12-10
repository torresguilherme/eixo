import ContactAPI from 'dashboard/api/contacts';
import CompanyAPI from 'dashboard/api/companies';
import { useCrmRelationOptions } from '../useCrmRelationOptions';

vi.mock('dashboard/api/contacts', () => ({
  default: { get: vi.fn(), search: vi.fn() },
}));
vi.mock('dashboard/api/companies', () => ({
  default: { get: vi.fn(), search: vi.fn() },
}));
vi.mock('dashboard/api/agents', () => ({ default: { get: vi.fn() } }));

describe('useCrmRelationOptions', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    ContactAPI.get.mockResolvedValue({
      data: { payload: [{ id: 1, name: 'Ana', email: 'ana@example.com' }] },
    });
    ContactAPI.search.mockResolvedValue({
      data: { payload: [{ id: 2, name: 'Bruno' }] },
    });
    CompanyAPI.get.mockResolvedValue({
      data: { payload: [{ id: 3, name: 'Aurora' }] },
    });
    CompanyAPI.search.mockResolvedValue({
      data: { payload: [{ id: 4, name: 'Boreal' }] },
    });
  });

  it('lists the first companies when the query is empty instead of calling search', async () => {
    const { loadOptions } = useCrmRelationOptions();

    const options = await loadOptions('company', '');

    expect(CompanyAPI.search).not.toHaveBeenCalled();
    expect(CompanyAPI.get).toHaveBeenCalledWith({ page: 1, sort: 'name' });
    expect(options).toEqual([{ value: 3, label: 'Aurora' }]);
  });

  it('searches companies when there is a query', async () => {
    const { loadOptions } = useCrmRelationOptions();

    const options = await loadOptions('company', 'bor');

    expect(CompanyAPI.search).toHaveBeenCalledWith('bor', 1, 'name');
    expect(options).toEqual([{ value: 4, label: 'Boreal' }]);
  });

  it('lists the first contacts for an empty query and searches otherwise', async () => {
    const { loadOptions } = useCrmRelationOptions();

    expect(await loadOptions('contact', '  ')).toEqual([
      { value: 1, label: 'Ana (ana@example.com)' },
    ]);
    expect(ContactAPI.search).not.toHaveBeenCalled();

    expect(await loadOptions('contact', 'bru')).toEqual([
      { value: 2, label: 'Bruno' },
    ]);
    expect(ContactAPI.search).toHaveBeenCalledWith('bru', 1, 'name');
  });
});
