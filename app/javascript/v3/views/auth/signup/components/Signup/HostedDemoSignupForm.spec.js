import { flushPromises, mount } from '@vue/test-utils';
import { createI18n } from 'vue-i18n';
import HostedDemoSignupForm from './HostedDemoSignupForm.vue';
import { registerHostedDemo } from '../../../../../api/auth';

const { push } = vi.hoisted(() => ({ push: vi.fn() }));
vi.mock('vue-router', () => ({ useRouter: () => ({ push }) }));
vi.mock('vuex', () => ({ useStore: () => ({ getters: {} }) }));
vi.mock('../../../../../api/auth', () => ({ registerHostedDemo: vi.fn() }));

const i18n = createI18n({ legacy: false, locale: 'en' });
const mountForm = () =>
  mount(HostedDemoSignupForm, {
    global: { plugins: [i18n], stubs: { Icon: true } },
  });

describe('HostedDemoSignupForm', () => {
  it('requires consent before registering a company and requesting confirmation', async () => {
    const wrapper = mountForm();
    await wrapper.get('#user_full_name').setValue('Ana Silva');
    await wrapper.get('#account_name').setValue('Casa Ipê');
    await wrapper.get('#email').setValue('ana@example.com');
    await wrapper.get('#password').setValue('Password1!');
    await wrapper.get('form').trigger('submit');

    expect(registerHostedDemo).not.toHaveBeenCalled();
    expect(wrapper.get('#accept_terms').attributes('aria-invalid')).toBe(
      'true'
    );

    await wrapper.get('#accept_terms').setValue(true);
    await wrapper.get('form').trigger('submit');
    await flushPromises();

    expect(registerHostedDemo).toHaveBeenCalledOnce();
    expect(registerHostedDemo).toHaveBeenCalledWith({
      user_full_name: 'Ana Silva',
      account_name: 'Casa Ipê',
      email: 'ana@example.com',
      password: 'Password1!',
      accept_terms: true,
    });
    expect(push).toHaveBeenCalledWith({
      name: 'auth_verify_email',
      state: { email: 'ana@example.com' },
    });
  });
});
