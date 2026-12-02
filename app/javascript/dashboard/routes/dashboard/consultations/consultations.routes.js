import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { INSTALLATION_TYPES } from 'dashboard/constants/installationTypes';
import { frontendURL } from '../../../helper/URLHelper';

import ConsultationsPage from './pages/ConsultationsPage.vue';

// The consultations API lives under `enterprise/`, so the dashboard routes are
// limited to installations that can serve them.
const meta = {
  permissions: ['administrator', 'agent'],
  featureFlag: FEATURE_FLAGS.CONSULTATIONS,
  installationTypes: [INSTALLATION_TYPES.CLOUD, INSTALLATION_TYPES.ENTERPRISE],
};

export const routes = [
  {
    // The bare path redirects to the list so bookmarks and the sidebar entry
    // always land on a named route.
    path: frontendURL('accounts/:accountId/consultations'),
    redirect: to => ({ name: 'consultations_index', params: to.params }),
  },
  {
    path: frontendURL('accounts/:accountId/consultations/list'),
    name: 'consultations_index',
    component: ConsultationsPage,
    meta,
  },
];
