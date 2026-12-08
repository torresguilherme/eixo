import { mount } from '@vue/test-utils';
import SamlSetupGuide from '../SamlSetupGuide.vue';

vi.mock('vue-i18n', () => ({
  useI18n: () => ({ t: key => key }),
}));

vi.mock('dashboard/composables/useAccount', () => ({
  useAccount: () => ({ accountId: { value: 1 } }),
}));

vi.mock('dashboard/composables', () => ({
  useAlert: vi.fn(),
}));

const mountComponent = (props = {}) =>
  mount(SamlSetupGuide, {
    props,
    global: {
      stubs: { NextButton: true },
    },
  });

describe('SamlSetupGuide', () => {
  beforeEach(() => {
    window.chatwootConfig = { allowedLoginMethods: ['email', 'saml'] };
  });

  it('renders the four ordered setup steps', () => {
    const wrapper = mountComponent({ spEntityId: 'sp-123' });
    const steps = wrapper.findAll('ol li');
    expect(steps).toHaveLength(4);
    expect(wrapper.text()).toContain(
      'SECURITY_SETTINGS.SAML.GUIDE.STEP_COPY.TITLE'
    );
    expect(wrapper.text()).toContain(
      'SECURITY_SETTINGS.SAML.GUIDE.STEP_TEST.TITLE'
    );
  });

  it('shows the ACS URL and the SP Entity ID to copy', () => {
    const wrapper = mountComponent({ spEntityId: 'sp-123' });
    expect(wrapper.text()).toContain('/omniauth/saml/callback?account_id=1');
    expect(wrapper.text()).toContain('sp-123');
  });

  it('warns when the SSO login option is turned off', () => {
    window.chatwootConfig = { allowedLoginMethods: ['email'] };
    const wrapper = mountComponent({ spEntityId: 'sp-123' });
    expect(wrapper.text()).toContain(
      'SECURITY_SETTINGS.SAML.GUIDE.PREREQUISITE_WARNING'
    );
  });

  it('hides the warning once the SSO login option is available', () => {
    const wrapper = mountComponent({ spEntityId: 'sp-123' });
    expect(wrapper.text()).not.toContain(
      'SECURITY_SETTINGS.SAML.GUIDE.PREREQUISITE_WARNING'
    );
  });
});
