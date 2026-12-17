import { createRouter, createMemoryHistory } from 'vue-router';
import { routes as pixRoutes } from '../pix/pix.routes';
import { routes as crmRoutes } from '../crm/crm.routes';
import { routes as proposalsRoutes } from '../proposals/proposals.routes';
import { routes as catalogRoutes } from '../catalog/catalog.routes';
import { routes as financeRoutes } from '../finance/finance.routes';

const stub = { template: '<div />' };
const withStubs = list =>
  list.map(route =>
    route.component ? { ...route, component: stub } : { ...route }
  );

const buildRouter = () =>
  createRouter({
    history: createMemoryHistory(),
    routes: withStubs([
      ...pixRoutes,
      ...crmRoutes,
      ...proposalsRoutes,
      ...catalogRoutes,
      ...financeRoutes,
    ]),
  });

const landOn = async path => {
  const router = buildRouter();
  await router.push(`/app/accounts/1/${path}`);
  return router.currentRoute.value;
};

describe('EIXO module routes', () => {
  it.each([
    ['pix/42', 'pix_detail_index'],
    ['crm/deals/7', 'crm_deal_detail_index'],
    ['proposals/3', 'proposal_detail_index'],
    ['proposals/3/edit', 'proposal_edit_index'],
    ['proposals/new', 'proposal_new_index'],
    ['catalog/products/9', 'catalog_product_detail_index'],
  ])('opens %s on %s', async (path, name) => {
    expect((await landOn(path)).name).toBe(name);
  });

  it.each([
    ['pix/charges', 'pix_index'],
    ['pix/abc/def', 'pix_index'],
    ['crm/deals/novo', 'crm_overview_index'],
    ['crm/whatever', 'crm_overview_index'],
    ['proposals/abc', 'proposals_index'],
    ['proposals/abc/edit', 'proposals_index'],
    ['catalog/products/abc', 'catalog_products_index'],
    ['finance/transactions/abc', 'finance_overview_index'],
  ])('sends the invalid path %s to %s', async (path, name) => {
    const route = await landOn(path);
    expect(route.name).toBe(name);
    expect(route.params.accountId).toBe('1');
  });
});
