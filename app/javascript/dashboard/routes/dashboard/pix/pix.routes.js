import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { INSTALLATION_TYPES } from 'dashboard/constants/installationTypes';
import { frontendURL } from '../../../helper/URLHelper';

import PixChargesPage from './pages/PixChargesPage.vue';
import PixChargeDetailPage from './pages/PixChargeDetailPage.vue';

// The pix charges API lives under `enterprise/`, so the dashboard routes are
// limited to installations that can serve them.
const meta = {
  permissions: ['administrator', 'agent'],
  featureFlag: FEATURE_FLAGS.PIX,
  installationTypes: [INSTALLATION_TYPES.CLOUD, INSTALLATION_TYPES.ENTERPRISE],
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
    path: frontendURL('accounts/:accountId/pix/:chargeId'),
    name: 'pix_detail_index',
    component: PixChargeDetailPage,
    meta,
  },
];
