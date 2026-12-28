import settings from './settings/settings.routes';
import conversation from './conversation/conversation.routes';
import { routes as searchRoutes } from '../../modules/search/search.routes';
import { routes as callRoutes } from './calls/routes';
import { routes as contactRoutes } from './contacts/routes';
import { routes as companyRoutes } from './companies/routes';
import { routes as inboxRoutes } from './inbox/routes';
import { frontendURL } from '../../helper/URLHelper';
import helpcenterRoutes from './helpcenter/helpcenter.routes';
import campaignsRoutes from './campaigns/campaigns.routes';
import { routes as captainRoutes } from './captain/captain.routes';
import { routes as copilotRoutes } from './copilot/routes';
import { routes as crmRoutes } from './crm/crm.routes';
import { routes as catalogRoutes } from './catalog/catalog.routes';
import { routes as trackingRoutes } from './tracking/tracking.routes';
import { routes as proposalsRoutes } from './proposals/proposals.routes';
import { routes as pixRoutes } from './pix/pix.routes';
import { routes as financeRoutes } from './finance/finance.routes';
import { routes as calendarRoutes } from './calendar/calendar.routes';
import { routes as consultationsRoutes } from './consultations/consultations.routes';
import AppContainer from './Dashboard.vue';
import Suspended from './suspended/Index.vue';
import NoAccounts from './noAccounts/Index.vue';
import ShopifySelectAccount from './shopify/SelectAccount.vue';
import OnboardingAccountDetails from './onboarding/Index.vue';
import OnboardingInboxSetup from './onboarding/InboxSetup.vue';
import SetupGuide from './gettingStarted/Index.vue';
import WhatsappGuide from './whatsappGuide/Index.vue';
import { routes as homeRoutes } from './home/home.routes';
import { HOSTED_DEMO_DATA_ROUTE } from './hostedDemo/useHostedDemo';

export default {
  routes: [
    {
      path: frontendURL('shopify/select-account'),
      name: 'shopify_select_account',
      component: ShopifySelectAccount,
    },
    {
      path: frontendURL('accounts/:accountId'),
      component: AppContainer,
      children: [
        {
          path: frontendURL('accounts/:accountId/meus-dados'),
          name: HOSTED_DEMO_DATA_ROUTE,
          beforeEnter: () =>
            window.chatwootConfig?.hostedDemoEnabled === true
              ? true
              : { name: 'eixo_home' },
          component: () => import('./hostedDemo/HostedDemoData.vue'),
        },
        {
          path: frontendURL('accounts/:accountId/getting-started'),
          name: 'setup_guide_index',
          meta: {
            permissions: ['administrator'],
          },
          component: SetupGuide,
        },
        {
          path: frontendURL('accounts/:accountId/whatsapp-guide'),
          name: 'whatsapp_guide_index',
          meta: {
            permissions: ['administrator', 'agent', 'custom_role'],
          },
          component: WhatsappGuide,
        },
        ...homeRoutes,
        ...captainRoutes,
        ...copilotRoutes,
        ...crmRoutes,
        ...catalogRoutes,
        ...trackingRoutes,
        ...proposalsRoutes,
        ...pixRoutes,
        ...financeRoutes,
        ...calendarRoutes,
        ...consultationsRoutes,
        ...inboxRoutes,
        ...conversation.routes,
        ...settings.routes,
        ...callRoutes,
        ...contactRoutes,
        ...companyRoutes,
        ...searchRoutes,
        ...helpcenterRoutes.routes,
        ...campaignsRoutes.routes,
      ],
    },
    {
      path: frontendURL('accounts/:accountId/onboarding'),
      name: 'onboarding_account_details',
      meta: {
        permissions: ['administrator', 'agent', 'custom_role'],
      },
      component: OnboardingAccountDetails,
    },
    {
      path: frontendURL('accounts/:accountId/onboarding/inbox-setup'),
      name: 'onboarding_inbox_setup',
      meta: {
        permissions: ['administrator', 'agent', 'custom_role'],
      },
      component: OnboardingInboxSetup,
    },
    {
      path: frontendURL('accounts/:accountId/suspended'),
      name: 'account_suspended',
      meta: {
        permissions: ['administrator', 'agent', 'custom_role'],
      },
      component: Suspended,
    },
    {
      path: frontendURL('no-accounts'),
      name: 'no_accounts',
      component: NoAccounts,
    },
    {
      // Install links from the tools catalog can't know the account; the router guard moves them into the current one
      path: frontendURL('captain/toolsets/install'),
      name: 'captain_toolset_install_link',
      component: { render: () => null },
    },
  ],
};
