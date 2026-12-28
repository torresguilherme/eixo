import { shallowMount } from '@vue/test-utils';

import Signup from './Index.vue';
import SignupForm from './components/Signup/Form.vue';
import HostedDemoSignupForm from './components/Signup/HostedDemoSignupForm.vue';
import AuthLayout from '../../../components/Layout/AuthLayout.vue';

vi.mock('vuex', () => ({
  useStore: () => ({
    getters: {
      'globalConfig/get': {
        installationName: 'Chatwoot',
        logo: '/logo.svg',
        logoDark: '/logo-dark.svg',
      },
    },
  }),
}));
vi.mock('shared/composables/useBranding', () => ({
  useBranding: () => ({
    replaceInstallationName: text => text.replace(/chatwoot/gi, 'Acme'),
  }),
}));

const mountComponent = props =>
  shallowMount(Signup, {
    props,
    global: {
      mocks: {
        $t: key => {
          const translations = {
            'REGISTER.SHOPIFY.TITLE': 'Set up Chatwoot for your Shopify store',
            'REGISTER.SHOPIFY.DESCRIPTION':
              'Create your Chatwoot account to continue.',
          };
          return translations[key] || key;
        },
      },
      stubs: {
        AuthLayout,
        RouterLink: {
          template: '<a><slot /></a>',
        },
      },
    },
  });

describe('Shopify signup', () => {
  it('passes the pending install token to the signup form', () => {
    const pendingInstallToken = 'a'.repeat(32);
    const wrapper = mountComponent({
      shopifyPendingInstall: pendingInstallToken,
    });

    expect(
      wrapper.findComponent(SignupForm).props('shopifyPendingInstall')
    ).toBe(pendingInstallToken);
    expect(wrapper.text()).toContain('Set up Acme for your Shopify store');
    expect(wrapper.text()).toContain('Create your Acme account to continue.');
    expect(wrapper.text()).not.toContain('Chatwoot');
    expect(wrapper.vm.loginRoute).toEqual({
      name: 'login',
      query: {
        redirect_url: `settings/integrations/shopify?shopify_pending_install=${pendingInstallToken}`,
      },
    });
    expect(wrapper.find('a').exists()).toBe(true);
  });

  it('preserves the regular signup experience without a token', () => {
    const wrapper = mountComponent({});

    expect(
      wrapper.findComponent(SignupForm).props('shopifyPendingInstall')
    ).toBe('');
    expect(wrapper.text()).toContain('REGISTER.TRY_WOOT');
    expect(wrapper.find('a').exists()).toBe(true);
  });
});

describe('Hosted demo signup', () => {
  beforeEach(() => {
    vi.stubGlobal('chatwootConfig', { hostedDemoSignupEnabled: true });
  });

  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it('uses the hosted demo form when admission is enabled', () => {
    const wrapper = mountComponent({});

    expect(wrapper.findComponent(HostedDemoSignupForm).exists()).toBe(true);
    expect(wrapper.findComponent(SignupForm).exists()).toBe(false);
    expect(wrapper.text()).toContain('HOSTED_DEMO.SIGNUP.TITLE');
  });

  it('keeps the Shopify form for a pending install', () => {
    const wrapper = mountComponent({ shopifyPendingInstall: 'a'.repeat(32) });

    expect(wrapper.findComponent(SignupForm).exists()).toBe(true);
    expect(wrapper.findComponent(HostedDemoSignupForm).exists()).toBe(false);
  });
});
