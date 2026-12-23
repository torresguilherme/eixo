import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { frontendURL } from '../../../helper/URLHelper';

import CrmOverviewPage from './pages/OverviewPage.vue';
import CrmPipelinePage from './pages/PipelinePage.vue';
import CrmDealsPage from './pages/DealsPage.vue';
import CrmDealDetailPage from './pages/DealDetailPage.vue';
import CrmSettingsPage from './pages/SettingsPage.vue';
import CrmTasksPage from './pages/TasksPage.vue';
import CrmReportsPage from './pages/ReportsPage.vue';
import CrmAutomationsPage from './pages/AutomationsPage.vue';
import CrmAutomationFlowEditorPage from './pages/AutomationFlowEditorPage.vue';

const meta = {
  permissions: ['administrator', 'agent'],
  featureFlag: FEATURE_FLAGS.CRM_PIPELINE,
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
    path: frontendURL('accounts/:accountId/crm/deals/:dealId(\\d+)'),
    name: 'crm_deal_detail_index',
    component: CrmDealDetailPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/crm/tasks'),
    name: 'crm_tasks_index',
    component: CrmTasksPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/crm/reports'),
    name: 'crm_reports_index',
    component: CrmReportsPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/crm/automations'),
    name: 'crm_automations_index',
    component: CrmAutomationsPage,
    meta: adminMeta,
  },
  {
    path: frontendURL('accounts/:accountId/crm/automations/new'),
    name: 'crm_automations_new',
    component: CrmAutomationFlowEditorPage,
    meta: adminMeta,
  },
  {
    path: frontendURL('accounts/:accountId/crm/automations/:flowId(\\d+)'),
    name: 'crm_automations_edit',
    component: CrmAutomationFlowEditorPage,
    meta: adminMeta,
  },
  {
    path: frontendURL('accounts/:accountId/crm/settings'),
    name: 'crm_settings_index',
    component: CrmSettingsPage,
    meta: adminMeta,
  },
  {
    // Unknown paths inside the module (typos, old bookmarks, non-numeric
    // ids) land on the module home instead of a blank screen.
    path: frontendURL('accounts/:accountId/crm/:pathMatch(.*)*'),
    redirect: to => ({
      name: 'crm_overview_index',
      params: { accountId: to.params.accountId },
    }),
  },
];
