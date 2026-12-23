import { frontendURL } from '../../../../helper/URLHelper';
import Central from './Central.vue';

export default {
  routes: [
    // The old address of the settings, kept for saved links.
    {
      path: frontendURL('accounts/:accountId/settings/ai-agent'),
      redirect: to => ({
        name: 'settings_ai_agent_central',
        params: to.params,
      }),
    },
    {
      path: frontendURL('accounts/:accountId/ai-agent'),
      name: 'settings_ai_agent_central',
      component: Central,
      meta: { permissions: ['administrator'] },
    },
  ],
};
