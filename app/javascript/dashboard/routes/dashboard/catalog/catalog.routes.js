import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { frontendURL } from '../../../helper/URLHelper';

import ProductsPage from './pages/ProductsPage.vue';
import ProductDetailPage from './pages/ProductDetailPage.vue';
import CategoriesPage from './pages/CategoriesPage.vue';
import CommercialRulesPage from './pages/CommercialRulesPage.vue';
import SuppliersPage from './pages/SuppliersPage.vue';

const meta = {
  permissions: ['administrator', 'agent'],
  featureFlag: FEATURE_FLAGS.CATALOG,
};

// Category and supplier management is restricted to administrators both in the
// UI and in the backend policies.
const adminMeta = {
  ...meta,
  permissions: ['administrator'],
};

export const routes = [
  {
    path: frontendURL('accounts/:accountId/catalog'),
    redirect: to => ({ name: 'catalog_products_index', params: to.params }),
  },
  {
    path: frontendURL('accounts/:accountId/catalog/products'),
    name: 'catalog_products_index',
    component: ProductsPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/catalog/products/:productId(\\d+)'),
    name: 'catalog_product_detail_index',
    component: ProductDetailPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/catalog/categories'),
    name: 'catalog_categories_index',
    component: CategoriesPage,
    meta: adminMeta,
  },
  {
    path: frontendURL('accounts/:accountId/catalog/suppliers'),
    name: 'catalog_suppliers_index',
    component: SuppliersPage,
    meta: adminMeta,
  },
  {
    path: frontendURL('accounts/:accountId/catalog/conditions'),
    name: 'catalog_rules_index',
    component: CommercialRulesPage,
    meta,
  },
  {
    // Unknown paths inside the module (typos, old bookmarks, non-numeric
    // ids) land on the module home instead of a blank screen.
    path: frontendURL('accounts/:accountId/catalog/:pathMatch(.*)*'),
    redirect: to => ({
      name: 'catalog_products_index',
      params: { accountId: to.params.accountId },
    }),
  },
];
