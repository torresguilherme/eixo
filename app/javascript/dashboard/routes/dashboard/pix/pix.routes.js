import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { frontendURL } from '../../../helper/URLHelper';

import PixChargesPage from './pages/PixChargesPage.vue';
import PixChargeDetailPage from './pages/PixChargeDetailPage.vue';

const meta = {
  permissions: ['administrator', 'agent'],
  featureFlag: FEATURE_FLAGS.PIX,
};

export const routes = [
  {
    // The bare path redirects to the list so bookmarks and the sidebar entry
    // always land on a named route.
    path: frontendURL('accounts/:accountId/pix'),
    redirect: to => ({ name: 'pix_index', params: to.params }),
  },
  {
    path: frontendURL('accounts/:accountId/pix/list'),
    name: 'pix_index',
    component: PixChargesPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/pix/:chargeId(\\d+)'),
    name: 'pix_detail_index',
    component: PixChargeDetailPage,
    meta,
  },
  {
    // Unknown paths inside the module (typos, old bookmarks, non-numeric
    // ids) land on the module home instead of a blank screen.
    path: frontendURL('accounts/:accountId/pix/:pathMatch(.*)*'),
    redirect: to => ({
      name: 'pix_index',
      params: { accountId: to.params.accountId },
    }),
  },
];
