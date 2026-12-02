import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { INSTALLATION_TYPES } from 'dashboard/constants/installationTypes';
import { frontendURL } from '../../../helper/URLHelper';

import CalendarEventsPage from './pages/CalendarEventsPage.vue';
import CalendarConnectionsPage from './pages/CalendarConnectionsPage.vue';

// The calendar API lives under `enterprise/`, so the dashboard routes are
// limited to installations that can serve them.
const meta = {
  permissions: ['administrator', 'agent'],
  featureFlag: FEATURE_FLAGS.CALENDAR,
  installationTypes: [INSTALLATION_TYPES.CLOUD, INSTALLATION_TYPES.ENTERPRISE],
};

export const routes = [
  {
    // The bare path redirects to the agenda so bookmarks and the sidebar entry
    // always land on a named route.
    path: frontendURL('accounts/:accountId/calendar'),
    redirect: to => ({ name: 'calendar_events_index', params: to.params }),
  },
  {
    path: frontendURL('accounts/:accountId/calendar/events'),
    name: 'calendar_events_index',
    component: CalendarEventsPage,
    meta,
  },
  {
    path: frontendURL('accounts/:accountId/calendar/connections'),
    name: 'calendar_connections_index',
    component: CalendarConnectionsPage,
    meta,
  },
];
