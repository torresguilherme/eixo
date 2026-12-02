import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { INSTALLATION_TYPES } from 'dashboard/constants/installationTypes';
import { frontendURL } from '../../../helper/URLHelper';

import FinanceOverviewPage from './pages/FinanceOverviewPage.vue';
import FinanceAccountsPage from './pages/FinanceAccountsPage.vue';
import FinanceCategoriesPage from './pages/FinanceCategoriesPage.vue';

// The finance API lives under `enterprise/`, so the dashboard routes are
// limited to installations that can serve them.
const meta = {
  permissions: ['administrator', 'agent'],
  featureFlag: FEATURE_FLAGS.FINANCE,
  installationTypes: [INSTALLATION_TYPES.CLOUD, INSTALLATION_TYPES.ENTERPRISE],
};

export const routes = [
  {
    // The bare path redirects to the overview so bookmarks and the sidebar
    // entry always land on a named route.
    path: frontendURL('accounts/:accountId/finance'),
    redirect: to => ({ name: 'finance_overview_index', params: to.params }),
  },
  {
    path: frontendURL('accounts/:accountId/finance/overview'),
    name: 'finance_overview_index',
    component: FinanceOverviewPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/finance/accounts'),
    name: 'finance_accounts_index',
    component: FinanceAccountsPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/finance/categories'),
    name: 'finance_categories_index',
    component: FinanceCategoriesPage,
    meta,
  },
];
