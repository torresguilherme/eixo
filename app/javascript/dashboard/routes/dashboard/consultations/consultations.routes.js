import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { frontendURL } from '../../../helper/URLHelper';

import ConsultationsPage from './pages/ConsultationsPage.vue';

const meta = {
  permissions: ['administrator', 'agent'],
  featureFlag: FEATURE_FLAGS.CONSULTATIONS,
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
