import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useMapGetter } from 'dashboard/composables/store';
import { usePolicy } from 'dashboard/composables/usePolicy';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import SearchAPI from 'dashboard/api/search';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import ProposalsAPI from 'dashboard/api/proposals/proposals';
import CompaniesAPI from 'dashboard/api/companies';
import PixChargesAPI from 'dashboard/api/pix/charges';
import CatalogProductsAPI from 'dashboard/api/catalog/products';
import { useSearchCommands } from '../useSearchCommands';

vi.mock('vue-i18n');
vi.mock('vue-router');
vi.mock('dashboard/composables/store');
vi.mock('dashboard/composables/usePolicy');
vi.mock('dashboard/api/search');
vi.mock('dashboard/api/crm/deals');
vi.mock('dashboard/api/proposals/proposals');
vi.mock('dashboard/api/companies');
vi.mock('dashboard/api/pix/charges');
vi.mock('dashboard/api/catalog/products');

const conversation = {
  id: 12,
  inbox_id: 3,
  meta: { sender: { name: 'Sarah Lane', thumbnail: 'sarah.png' } },
  last_non_activity_message: { content: 'Invoice question' },
};

describe('useSearchCommands', () => {
  let getters;
  let userPermissions;

  let disabledFeatures;

  beforeEach(() => {
    userPermissions = ['administrator'];
    getters = {
      getCurrentAccountId: 1,
      getAllConversations: [conversation],
      'inboxes/getInbox': () => ({ name: 'Support' }),
    };
    useI18n.mockReturnValue({ t: key => key });
    useRouter.mockReturnValue({ push: vi.fn() });
    useMapGetter.mockImplementation(key => ({ value: getters[key] }));
    disabledFeatures = [];
    usePolicy.mockReturnValue({
      checkPermissions: required =>
        required.some(permission => userPermissions.includes(permission)),
      isFeatureFlagEnabled: flag => !disabledFeatures.includes(flag),
    });
    SearchAPI.conversations.mockResolvedValue({
      data: {
        payload: {
          conversations: [
            {
              id: 12,
              contact: { name: 'Sarah Lane' },
              inbox: { name: 'Support' },
              message: { content: 'Invoice question' },
            },
            {
              id: 40,
              contact: { name: 'Sarah Connor' },
              inbox: { name: 'Sales' },
              message: { content: 'Hi' },
            },
          ],
        },
      },
    });
    SearchAPI.contacts.mockResolvedValue({
      data: {
        payload: { contacts: [{ id: 5, name: 'Sarah Lane', email: 's@x.io' }] },
      },
    });
    SearchAPI.articles.mockResolvedValue({
      data: {
        payload: {
          articles: [
            {
              id: 8,
              title: 'Refunds',
              portal_slug: 'help',
              locale: 'en',
              category_name: 'Billing',
            },
          ],
        },
      },
    });
  });

  it('answers from the loaded conversations without a request', () => {
    const { searchLoadedConversations } = useSearchCommands();
    const [item] = searchLoadedConversations({ text: 'sar' });

    expect(SearchAPI.conversations).not.toHaveBeenCalled();
    expect(item).toEqual(
      expect.objectContaining({
        id: 'conversation-12',
        title: 'Sarah Lane',
        subtitle: 'Invoice question',
        badge: 'Support',
        avatar: { name: 'Sarah Lane', src: 'sarah.png' },
      })
    );
  });

  it('opens the conversation when a result runs', () => {
    const { searchLoadedConversations } = useSearchCommands();
    searchLoadedConversations({ text: 'sar' })[0].run();

    expect(useRouter().push).toHaveBeenCalledWith(
      '/app/accounts/1/conversations/12'
    );
  });

  it('searches conversations remotely with the abort signal', async () => {
    const { searchConversations } = useSearchCommands();
    const signal = new AbortController().signal;
    const items = await searchConversations({ text: 'sarah', signal });

    expect(SearchAPI.conversations).toHaveBeenCalledWith({
      q: 'sarah',
      signal,
    });
    expect(items.map(item => item.id)).toEqual([
      'conversation-12',
      'conversation-40',
    ]);
  });

  it('maps contacts and articles to their pages', async () => {
    const { searchContacts, searchArticles } = useSearchCommands();
    const [contact] = await searchContacts({ text: 'sarah' });
    const [article] = await searchArticles({ text: 'refund' });

    contact.run();
    expect(useRouter().push).toHaveBeenCalledWith('/app/accounts/1/contacts/5');
    expect(contact.subtitle).toBe('s@x.io');

    article.run();
    expect(useRouter().push).toHaveBeenCalledWith(
      '/app/accounts/1/portals/help/en/articles/edit/8'
    );
    expect(article.subtitle).toBe('Billing');
  });

  it('returns nothing when the user may not search that record', async () => {
    userPermissions = [];
    const { searchLoadedConversations, searchContacts } = useSearchCommands();

    expect(searchLoadedConversations({ text: 'sar' })).toEqual([]);
    expect(await searchContacts({ text: 'sar' })).toEqual([]);
    expect(SearchAPI.contacts).not.toHaveBeenCalled();
  });

  it('leaves contacts alone when the CRM feature is off', async () => {
    disabledFeatures = [FEATURE_FLAGS.CRM];
    const { searchContacts } = useSearchCommands();

    expect(await searchContacts({ text: 'sar' })).toEqual([]);
    expect(SearchAPI.contacts).not.toHaveBeenCalled();
  });

  it('offers the full search page for the query', () => {
    const { searchEverything } = useSearchCommands();
    const [item] = searchEverything({ text: 'sarah' });
    item.run();

    expect(useRouter().push).toHaveBeenCalledWith({
      name: 'search',
      query: { q: 'sarah' },
    });
  });

  it('offers the full search page to users who can only search articles', () => {
    userPermissions = ['knowledge_base_manage'];
    const { searchEverything } = useSearchCommands();
    expect(searchEverything({ text: 'sarah' })).toHaveLength(1);
  });

  it('finds deals by name and opens the deal', async () => {
    CrmDealsAPI.get.mockResolvedValue({
      data: {
        payload: [
          {
            id: 9,
            name: 'Implante Ana',
            value: 1500,
            currency: 'BRL',
            contact: { name: 'Ana' },
            pipeline_stage: { name: 'Proposta' },
          },
        ],
      },
    });
    const { searchDeals } = useSearchCommands();
    const [item] = await searchDeals({ text: 'impl' });

    expect(CrmDealsAPI.get).toHaveBeenCalledWith(
      { q: 'impl' },
      { signal: undefined }
    );
    expect(item).toMatchObject({
      id: 'deal-9',
      title: 'Implante Ana',
      subtitle: 'Ana · Proposta',
      section: 'COMMAND_BAR.SECTIONS.DEALS',
    });
    item.run();
    expect(useRouter().push).toHaveBeenCalledWith(
      '/app/accounts/1/crm/deals/9'
    );
  });

  it('finds proposals by number and opens the proposal', async () => {
    ProposalsAPI.get.mockResolvedValue({
      data: {
        payload: [
          {
            id: 4,
            number: 'P-0004',
            title: 'Clareamento',
            total: 800,
            currency: 'BRL',
            contact: { name: 'Bia' },
          },
        ],
      },
    });
    const { searchProposals } = useSearchCommands();
    const [item] = await searchProposals({ text: 'P-00' });

    expect(item).toMatchObject({
      title: 'P-0004 · Clareamento',
      subtitle: 'Bia',
      section: 'COMMAND_BAR.SECTIONS.PROPOSALS',
    });
    item.run();
    expect(useRouter().push).toHaveBeenCalledWith(
      '/app/accounts/1/proposals/4'
    );
  });

  it('leaves deals and proposals alone when their modules are off', async () => {
    CrmDealsAPI.get.mockClear();
    ProposalsAPI.get.mockClear();
    disabledFeatures = [FEATURE_FLAGS.CRM_PIPELINE, FEATURE_FLAGS.PROPOSALS];
    const { searchDeals, searchProposals } = useSearchCommands();

    expect(await searchDeals({ text: 'impl' })).toEqual([]);
    expect(await searchProposals({ text: 'impl' })).toEqual([]);
    expect(CrmDealsAPI.get).not.toHaveBeenCalled();
    expect(ProposalsAPI.get).not.toHaveBeenCalled();
  });

  it('opens a company, Pix charge and product in the account that returned them', async () => {
    CompaniesAPI.search.mockResolvedValue({
      data: { payload: [{ id: 3, name: 'Acme', domain: 'acme.example' }] },
    });
    PixChargesAPI.get.mockResolvedValue({
      data: { payload: [{ id: 4, description: 'Acme invoice', amount: 55 }] },
    });
    CatalogProductsAPI.get.mockResolvedValue({
      data: { payload: [{ id: 5, name: 'Acme kit', sku: 'ACME-5' }] },
    });
    const { searchCompanies, searchPixCharges, searchProducts } =
      useSearchCommands();
    const signal = new AbortController().signal;
    const request = { text: 'acme', signal };
    const [[company], [pix], [product]] = await Promise.all([
      searchCompanies(request),
      searchPixCharges(request),
      searchProducts(request),
    ]);

    expect(CompaniesAPI.search).toHaveBeenCalledWith('acme', 1, 'name', {
      signal,
    });
    expect(PixChargesAPI.get).toHaveBeenCalledWith({ q: 'acme' }, { signal });
    expect(CatalogProductsAPI.get).toHaveBeenCalledWith(
      { q: 'acme', limit: 6 },
      { signal }
    );
    expect(company.subtitle).toBe('acme.example');
    expect(pix.title).toBe('Acme invoice');
    expect(product.subtitle).toBe('ACME-5');
    getters.getCurrentAccountId = 2;
    [company, pix, product].forEach(item => item.run());
    expect(useRouter().push.mock.calls).toEqual([
      ['/app/accounts/1/companies/3'],
      ['/app/accounts/1/pix/4'],
      ['/app/accounts/1/catalog/products/5'],
    ]);
  });

  it('skips requests for unavailable commercial modules', async () => {
    CompaniesAPI.search.mockClear();
    PixChargesAPI.get.mockClear();
    CatalogProductsAPI.get.mockClear();
    disabledFeatures = [
      FEATURE_FLAGS.COMPANIES,
      FEATURE_FLAGS.PIX,
      FEATURE_FLAGS.CATALOG,
    ];
    const { searchCompanies, searchPixCharges, searchProducts } =
      useSearchCommands();

    const requests = [searchCompanies, searchPixCharges, searchProducts].map(
      search => search({ text: 'acme' })
    );
    expect(await Promise.all(requests)).toEqual([[], [], []]);
    expect(CompaniesAPI.search).not.toHaveBeenCalled();
    expect(PixChargesAPI.get).not.toHaveBeenCalled();
    expect(CatalogProductsAPI.get).not.toHaveBeenCalled();
  });
});
