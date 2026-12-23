import { OPEN_NEW_QUERY_KEY } from 'dashboard/composables/useOpenNewFromQuery';

// The guided setup roadmap. Each step points at an existing dashboard/settings
// screen; the guide only orchestrates the walkthrough and records progress.
//
// `routeName` is the screen the admin works on once the step is done.
// `openRouteName` (optional) is where "Configurar" should land while the step is
// pending — usually the create flow for that resource. `openQuery` (optional)
// is added to the link so the target screen opens its create dialog directly,
// which saves the "open list, click New" detour.
//
// `essential` steps are the shortest path to a first commercial result
// (profile, pipeline, Pix receiver); the home page and the setup reminder
// suggest them first. Channels and the team stay recommended but optional:
// the commercial modules work before any external channel is connected.
//
// `detect` names an entry in the detector map (see useSetupGuideProgress.js).
// Steps without a detector rely on the admin marking them done or skipping.
const OPEN_NEW_QUERY = { [OPEN_NEW_QUERY_KEY]: '1' };

export const SETUP_GUIDE_SECTIONS = [
  {
    id: 'workspace',
    icon: 'i-lucide-layout-grid',
    titleKey: 'SETUP_GUIDE.SECTIONS.WORKSPACE.TITLE',
    descriptionKey: 'SETUP_GUIDE.SECTIONS.WORKSPACE.DESCRIPTION',
    steps: [
      {
        id: 'account',
        essential: true,
        icon: 'i-lucide-building-2',
        routeName: 'general_settings_index',
        detect: 'account',
        titleKey: 'SETUP_GUIDE.STEPS.ACCOUNT.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.ACCOUNT.DESCRIPTION',
      },
      {
        id: 'inbox',
        icon: 'i-lucide-inbox',
        routeName: 'settings_inbox_list',
        openRouteName: 'settings_inbox_new',
        detect: 'inboxes',
        titleKey: 'SETUP_GUIDE.STEPS.INBOX.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.INBOX.DESCRIPTION',
      },
      {
        id: 'agents',
        icon: 'i-lucide-users',
        routeName: 'agent_list',
        openQuery: OPEN_NEW_QUERY,
        detect: 'agents',
        titleKey: 'SETUP_GUIDE.STEPS.AGENTS.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.AGENTS.DESCRIPTION',
      },
      {
        id: 'teams',
        icon: 'i-lucide-users-round',
        routeName: 'settings_teams_list',
        openRouteName: 'settings_teams_new',
        detect: 'teams',
        titleKey: 'SETUP_GUIDE.STEPS.TEAMS.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.TEAMS.DESCRIPTION',
      },
    ],
  },
  {
    id: 'business',
    icon: 'i-lucide-briefcase',
    titleKey: 'SETUP_GUIDE.SECTIONS.BUSINESS.TITLE',
    descriptionKey: 'SETUP_GUIDE.SECTIONS.BUSINESS.DESCRIPTION',
    steps: [
      {
        id: 'crm',
        essential: true,
        icon: 'i-lucide-target',
        routeName: 'crm_pipeline_index',
        openRouteName: 'crm_settings_index',
        detect: 'pipelines',
        openQuery: OPEN_NEW_QUERY,
        titleKey: 'SETUP_GUIDE.STEPS.CRM.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.CRM.DESCRIPTION',
      },
      {
        id: 'pix',
        essential: true,
        // Pix is a Brazilian payment method: other accounts don't see it.
        brazilOnly: true,
        icon: 'i-lucide-qr-code',
        routeName: 'pix_index',
        detect: 'pixReceiver',
        titleKey: 'SETUP_GUIDE.STEPS.PIX.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.PIX.DESCRIPTION',
      },
      {
        id: 'catalog',
        icon: 'i-lucide-package',
        routeName: 'catalog_products_index',
        openQuery: OPEN_NEW_QUERY,
        titleKey: 'SETUP_GUIDE.STEPS.CATALOG.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.CATALOG.DESCRIPTION',
      },
      {
        id: 'finance',
        icon: 'i-lucide-wallet',
        routeName: 'finance_accounts_index',
        openQuery: OPEN_NEW_QUERY,
        titleKey: 'SETUP_GUIDE.STEPS.FINANCE.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.FINANCE.DESCRIPTION',
      },
      {
        id: 'calendar',
        icon: 'i-lucide-calendar-days',
        routeName: 'calendar_events_index',
        openQuery: OPEN_NEW_QUERY,
        titleKey: 'SETUP_GUIDE.STEPS.CALENDAR.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.CALENDAR.DESCRIPTION',
      },
    ],
  },
  {
    id: 'service',
    icon: 'i-lucide-messages-square',
    titleKey: 'SETUP_GUIDE.SECTIONS.SERVICE.TITLE',
    descriptionKey: 'SETUP_GUIDE.SECTIONS.SERVICE.DESCRIPTION',
    steps: [
      {
        id: 'ai_agent',
        icon: 'i-lucide-headset',
        detect: 'aiAgent',
        routeName: 'settings_ai_agent_central',
        titleKey: 'SETUP_GUIDE.STEPS.AI_AGENT.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.AI_AGENT.DESCRIPTION',
      },
      {
        id: 'canned',
        icon: 'i-lucide-message-square-quote',
        detect: 'canned',
        routeName: 'canned_list',
        openQuery: OPEN_NEW_QUERY,
        titleKey: 'SETUP_GUIDE.STEPS.CANNED.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.CANNED.DESCRIPTION',
      },
      {
        id: 'labels',
        icon: 'i-lucide-tags',
        routeName: 'labels_list',
        openQuery: OPEN_NEW_QUERY,
        detect: 'labels',
        titleKey: 'SETUP_GUIDE.STEPS.LABELS.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.LABELS.DESCRIPTION',
      },
      {
        id: 'automation',
        icon: 'i-lucide-bolt',
        routeName: 'automation_list',
        openQuery: OPEN_NEW_QUERY,
        titleKey: 'SETUP_GUIDE.STEPS.AUTOMATION.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.AUTOMATION.DESCRIPTION',
      },
      {
        id: 'helpcenter',
        icon: 'i-lucide-book-open',
        routeName: 'portals_index',
        openRouteName: 'portals_new',
        detect: 'portals',
        titleKey: 'SETUP_GUIDE.STEPS.HELPCENTER.TITLE',
        descriptionKey: 'SETUP_GUIDE.STEPS.HELPCENTER.DESCRIPTION',
      },
    ],
  },
];

export const SETUP_GUIDE_STEP_IDS = SETUP_GUIDE_SECTIONS.flatMap(section =>
  section.steps.map(step => step.id)
);
