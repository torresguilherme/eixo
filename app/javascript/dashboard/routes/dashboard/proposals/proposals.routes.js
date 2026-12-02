import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { INSTALLATION_TYPES } from 'dashboard/constants/installationTypes';
import { frontendURL } from '../../../helper/URLHelper';

import ProposalsPage from './pages/ProposalsPage.vue';
import ProposalDetailPage from './pages/ProposalDetailPage.vue';
import ProposalFormPage from './pages/ProposalFormPage.vue';
import ProposalTemplatesPage from './pages/ProposalTemplatesPage.vue';
import ProposalDocumentsPage from './pages/ProposalDocumentsPage.vue';

// The proposals API lives under `enterprise/`, so the dashboard routes are
// limited to installations that can serve them.
const meta = {
  permissions: ['administrator', 'agent'],
  featureFlag: FEATURE_FLAGS.PROPOSALS,
  installationTypes: [INSTALLATION_TYPES.CLOUD, INSTALLATION_TYPES.ENTERPRISE],
};

export const routes = [
  {
    // The bare path redirects to the list so bookmarks and the sidebar entry
    // always land on a named route.
    path: frontendURL('accounts/:accountId/proposals'),
    redirect: to => ({ name: 'proposals_index', params: to.params }),
  },
  {
    path: frontendURL('accounts/:accountId/proposals/list'),
    name: 'proposals_index',
    component: ProposalsPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/proposals/new'),
    name: 'proposal_new_index',
    component: ProposalFormPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/proposals/templates'),
    name: 'proposal_templates_index',
    component: ProposalTemplatesPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/proposals/documents'),
    name: 'proposal_documents_index',
    component: ProposalDocumentsPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/proposals/:proposalId'),
    name: 'proposal_detail_index',
    component: ProposalDetailPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/proposals/:proposalId/edit'),
    name: 'proposal_edit_index',
    component: ProposalFormPage,
    meta,
  },
];
