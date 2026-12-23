import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import {
  ADMINISTRATOR_ROLE,
  FINANCE_PERMISSIONS,
} from 'dashboard/constants/permissions';
import { frontendURL } from '../../../helper/URLHelper';

import FinanceOverviewPage from './pages/FinanceOverviewPage.vue';
import FinanceAccountsPage from './pages/FinanceAccountsPage.vue';
import FinanceCategoriesPage from './pages/FinanceCategoriesPage.vue';
import FinanceTransactionPage from './pages/FinanceTransactionPage.vue';

const meta = {
  permissions: [ADMINISTRATOR_ROLE, FINANCE_PERMISSIONS.VIEW],
  featureFlag: FEATURE_FLAGS.FINANCE,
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
  {
    path: frontendURL(
      'accounts/:accountId/finance/transactions/:transactionId(\\d+)'
    ),
    name: 'finance_transaction_index',
    component: FinanceTransactionPage,
    meta,
  },
  {
    // Unknown paths inside the module (typos, old bookmarks, non-numeric
    // ids) land on the module home instead of a blank screen.
    path: frontendURL('accounts/:accountId/finance/:pathMatch(.*)*'),
    redirect: to => ({
      name: 'finance_overview_index',
      params: { accountId: to.params.accountId },
    }),
  },
];
