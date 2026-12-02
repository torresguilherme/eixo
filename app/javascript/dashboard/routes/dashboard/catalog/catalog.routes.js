import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { INSTALLATION_TYPES } from 'dashboard/constants/installationTypes';
import { frontendURL } from '../../../helper/URLHelper';

import ProductsPage from './pages/ProductsPage.vue';
import ProductDetailPage from './pages/ProductDetailPage.vue';
import CategoriesPage from './pages/CategoriesPage.vue';
import SuppliersPage from './pages/SuppliersPage.vue';

// The catalog API lives under `enterprise/`, so the dashboard routes are limited
// to installations that can serve them.
const meta = {
  permissions: ['administrator', 'agent'],
  featureFlag: FEATURE_FLAGS.CATALOG,
  installationTypes: [INSTALLATION_TYPES.CLOUD, INSTALLATION_TYPES.ENTERPRISE],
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
    path: frontendURL('accounts/:accountId/catalog/products/:productId'),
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
];
