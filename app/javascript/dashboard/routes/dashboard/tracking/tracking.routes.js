import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { frontendURL } from '../../../helper/URLHelper';

import TrackingOverviewPage from './pages/TrackingOverviewPage.vue';
import TrackingLinksPage from './pages/TrackingLinksPage.vue';
import TrackingCampaignsPage from './pages/TrackingCampaignsPage.vue';
import TrackingJourneysPage from './pages/TrackingJourneysPage.vue';

const meta = {
  permissions: ['administrator', 'agent'],
  featureFlag: FEATURE_FLAGS.TRACKING,
};

export const routes = [
  {
    path: frontendURL('accounts/:accountId/tracking'),
    redirect: to => ({ name: 'tracking_overview_index', params: to.params }),
  },
  {
    path: frontendURL('accounts/:accountId/tracking/overview'),
    name: 'tracking_overview_index',
    component: TrackingOverviewPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/tracking/links'),
    name: 'tracking_links_index',
    component: TrackingLinksPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/tracking/campaigns'),
    name: 'tracking_campaigns_index',
    component: TrackingCampaignsPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/tracking/journeys'),
    name: 'tracking_journeys_index',
    component: TrackingJourneysPage,
    meta,
  },
];
