import { frontendURL } from '../../../../helper/URLHelper';
import SettingsWrapper from '../SettingsWrapper.vue';
import Index from './Index.vue';
import Central from './Central.vue';

// Two screens live side by side while the central is validated:
//   settings_ai_agent          - the old settings screen, one long page of steps
//   settings_ai_agent_central  - the new central, a full-width module page
// The old one keeps its settings wrapper; the central is a module page (like
// CRM) so the six sections have room to breathe.
export default {
  routes: [
    {
      path: frontendURL('accounts/:accountId/settings/ai-agent'),
      component: SettingsWrapper,
      meta: { permissions: ['administrator'] },
      children: [
        {
          path: '',
          name: 'settings_ai_agent',
          component: Index,
          meta: { permissions: ['administrator'], reuseOnQueryChange: true },
        },
      ],
    },
    {
      path: frontendURL('accounts/:accountId/ai-agent'),
      name: 'settings_ai_agent_central',
      component: Central,
      meta: { permissions: ['administrator'] },
    },
  ],
};
