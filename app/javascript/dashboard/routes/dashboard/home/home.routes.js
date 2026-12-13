import { frontendURL } from '../../../helper/URLHelper';
import HomePage from './HomePage.vue';

// The page everyone lands on after signing in: a short read of the company
// (conversations, tasks, pipeline, channels) and, for administrators, how far
// the setup is. Same audience as the conversation list.
export const routes = [
  {
    path: frontendURL('accounts/:accountId/inicio'),
    name: 'eixo_home',
    meta: {
      permissions: [
        'administrator',
        'agent',
        'conversation_manage',
        'conversation_unassigned_manage',
        'conversation_participating_manage',
      ],
    },
    component: HomePage,
  },
];
