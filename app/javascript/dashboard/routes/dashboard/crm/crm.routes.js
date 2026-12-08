import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { INSTALLATION_TYPES } from 'dashboard/constants/installationTypes';
import { frontendURL } from '../../../helper/URLHelper';

import CrmOverviewPage from './pages/OverviewPage.vue';
import CrmPipelinePage from './pages/PipelinePage.vue';
import CrmDealsPage from './pages/DealsPage.vue';
import CrmDealDetailPage from './pages/DealDetailPage.vue';
import CrmAutomationsPage from './pages/AutomationsPage.vue';
import CrmSettingsPage from './pages/SettingsPage.vue';

const meta = {
  permissions: ['administrator', 'agent'],
  featureFlag: FEATURE_FLAGS.CRM_PIPELINE,
  installationTypes: [INSTALLATION_TYPES.CLOUD, INSTALLATION_TYPES.ENTERPRISE],
};

// Pipeline/stage management is restricted to administrators both in the UI and
// in the backend policies.
const adminMeta = {
  ...meta,
  permissions: ['administrator'],
};

export const routes = [
  {
    path: frontendURL('accounts/:accountId/crm'),
    redirect: to => ({ name: 'crm_overview_index', params: to.params }),
  },
  {
    path: frontendURL('accounts/:accountId/crm/overview'),
    name: 'crm_overview_index',
    component: CrmOverviewPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/crm/pipeline'),
    name: 'crm_pipeline_index',
    component: CrmPipelinePage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/crm/deals'),
    name: 'crm_deals_index',
    component: CrmDealsPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/crm/deals/:dealId'),
    name: 'crm_deal_detail_index',
    component: CrmDealDetailPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/crm/automations'),
    name: 'crm_automations_index',
    component: CrmAutomationsPage,
    meta: adminMeta,
  },
  {
    path: frontendURL('accounts/:accountId/crm/settings'),
    name: 'crm_settings_index',
    component: CrmSettingsPage,
    meta: adminMeta,
  },
];
