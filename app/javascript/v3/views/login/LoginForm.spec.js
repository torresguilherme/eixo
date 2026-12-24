import { flushPromises, mount } from '@vue/test-utils';
import Login from './Index.vue';
import { login } from '../../api/auth';

vi.mock('../../api/auth', () => ({ login: vi.fn() }));
vi.mock('shared/composables/useBranding', () => ({
  useBranding: () => ({ replaceInstallationName: text => text }),
}));
vi.mock('vuex', async importOriginal => ({
  ...(await importOriginal()),
  mapGetters: () => ({ globalConfig: () => ({}) }),
}));

const mountLogin = () =>
  mount(Login, {
    attachTo: document.body,
    global: {
      mocks: { $t: key => key, $route: { query: {} } },
      stubs: {
        AuthLayout: { template: '<div><slot /></div>' },
        RouterLink: { template: '<a><slot /></a>' },
      },
    },
  });

const fillAndSubmit = async (wrapper, email, password) => {
  await wrapper.find('[data-testid="email_input"]').setValue(email);
  await wrapper.find('[data-testid="password_input"]').setValue(password);
  await wrapper.find('form').trigger('submit');
  await flushPromises();
};

describe('login form', () => {
  let wrapper;

  beforeEach(() => {
    vi.clearAllMocks();
    window.chatwootConfig = {
      allowedLoginMethods: ['email'],
      signupEnabled: 'false',
    };
    wrapper = mountLogin();
  });

  afterEach(() => wrapper.unmount());

  it('lets password managers recognise both fields', () => {
    const email = wrapper.find('[data-testid="email_input"]');
    const password = wrapper.find('[data-testid="password_input"]');

    expect(email.attributes('autocomplete')).toBe('username');
    expect(password.attributes('autocomplete')).toBe('current-password');
  });

  it('only offers what is configured', () => {
    expect(wrapper.text()).not.toContain('LOGIN.SAML.LABEL');
    expect(wrapper.text()).not.toContain('LOGIN.CREATE_NEW_ACCOUNT');
    expect(wrapper.text()).toContain('LOGIN.FORGOT_PASSWORD');
  });

  it('points at the first field that needs attention', async () => {
    await fillAndSubmit(wrapper, 'nome', '');

    expect(login).not.toHaveBeenCalled();
    expect(wrapper.text()).toContain('LOGIN.EMAIL.ERROR');
    expect(wrapper.text()).toContain('LOGIN.PASSWORD.ERROR');
    expect(document.activeElement.id).toBe('email_address');
  });

  it.each([
    [401, 'LOGIN.API.UNAUTH'],
    [429, 'LOGIN.API.RATE_LIMIT'],
    [502, 'LOGIN.API.ERROR_MESSAGE'],
  ])('explains an answer with status %s', async (status, message) => {
    const error = Object.assign(new Error('detail'), { response: { status } });
    login.mockRejectedValueOnce(error);
    await fillAndSubmit(wrapper, 'ana@example.com', 'Senha#1');

    const alert = wrapper.find('[role="alert"]');
    expect(alert.text()).toBe(message);
    expect(wrapper.text()).not.toContain('detail');
  });

  it('says the server is out of reach when there is no answer', async () => {
    login.mockRejectedValueOnce(new Error('Network Error'));
    await fillAndSubmit(wrapper, 'ana@example.com', 'Senha#1');

    expect(wrapper.find('[role="alert"]').text()).toBe(
      'LOGIN.API.ERROR_MESSAGE'
    );
  });
});
