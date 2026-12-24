import { flushPromises, mount } from '@vue/test-utils';
import Confirmation from './Index.vue';
import { resendConfirmation, verifyPasswordToken } from '../../../api/auth';

const push = vi.fn();
vi.mock('../../../api/auth');
vi.mock('vue-router', () => ({ useRouter: () => ({ push }) }));
vi.mock('vuex', () => ({
  useStore: () => ({ getters: { 'globalConfig/get': {} } }),
}));
vi.mock('vue-i18n', async importOriginal => ({
  ...(await importOriginal()),
  useI18n: () => ({ t: key => key }),
}));

const refusal = (status, errorCode) =>
  Object.assign(new Error('x'), {
    errorCode,
    cause: status ? { response: { status } } : {},
  });

const render = async error => {
  verifyPasswordToken.mockRejectedValue(error);
  const wrapper = mount(Confirmation, {
    props: { confirmationToken: 'token', redirectUrl: 'settings/billing' },
    global: { mocks: { $t: key => key }, stubs: { RouterLink: true } },
    attachTo: document.body,
  });
  await flushPromises();
  return wrapper;
};

describe('email confirmation', () => {
  beforeEach(() => vi.clearAllMocks());

  it('sends who already confirmed to sign in', async () => {
    const wrapper = await render(refusal(422, 'already_confirmed'));

    expect(wrapper.find('h1').text()).toContain('ALREADY_CONFIRMED');
    await wrapper.find('[data-testid=sign_in_button]').trigger('click');
    expect(push).toHaveBeenCalledWith({
      name: 'login',
      query: { redirect_url: 'settings/billing' },
    });
  });

  it('offers a new link when the link does not work, and checks the address', async () => {
    const wrapper = await render(refusal(422, 'expired_token'));
    expect(wrapper.find('h1').text()).toContain('INVALID');

    await wrapper.find('form').trigger('submit');
    expect(resendConfirmation).not.toHaveBeenCalled();

    await wrapper.find('input').setValue('ana@example.com');
    await wrapper.find('form').trigger('submit');
    await flushPromises();
    expect(resendConfirmation).toHaveBeenCalledWith(
      expect.objectContaining({
        email: 'ana@example.com',
        redirectUrl: 'settings/billing',
      })
    );
    expect(wrapper.text()).toContain('REGISTER.CONFIRMATION.INVALID.SENT');
  });

  it('does not blame the link for a dropped connection', async () => {
    const wrapper = await render(refusal());

    expect(wrapper.find('h1').text()).toContain('CONNECTION');
    await wrapper.find('[data-testid=retry_button]').trigger('click');
    expect(verifyPasswordToken).toHaveBeenCalledTimes(2);
  });
});
