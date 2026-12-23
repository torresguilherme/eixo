import { ref } from 'vue';
import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import { useAdmin } from 'dashboard/composables/useAdmin';
import PixChargeForm from '../PixChargeForm.vue';

vi.mock('dashboard/composables/useAdmin');

withFullI18n();

const mountForm = (props = {}, { isAdmin = true } = {}) => {
  useAdmin.mockReturnValue({ isAdmin: ref(isAdmin) });
  return mount(PixChargeForm, {
    props: { receiver: { configured: true }, ...props },
    // ComboBox loads remote options on open, which this unit test does not
    // exercise, so it is replaced with a stub.
    global: { stubs: { ComboBox: true } },
  });
};

const inputByLabel = (wrapper, label) => {
  const labelEl = wrapper
    .findAll('label')
    .find(element => element.text().trim() === label);
  const id = labelEl.attributes('for');
  return wrapper.find(`input#${id}`);
};

const fillRequiredFields = async wrapper => {
  await inputByLabel(wrapper, 'Amount').setValue('150');
  await inputByLabel(wrapper, 'Pix key').setValue('qa@acme.inc');
  await inputByLabel(wrapper, 'Receiver name').setValue('Aurora Ambientes');
  await inputByLabel(wrapper, 'Receiver city').setValue('SAO PAULO');
};

describe('PixChargeForm', () => {
  it('does not submit while the Pix key and receiver name are empty', async () => {
    const wrapper = mountForm();

    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
  });

  it('does not submit without a positive amount', async () => {
    const wrapper = mountForm();
    await inputByLabel(wrapper, 'Pix key').setValue('qa@acme.inc');
    await inputByLabel(wrapper, 'Receiver name').setValue('Aurora Ambientes');
    await inputByLabel(wrapper, 'Receiver city').setValue('SAO PAULO');

    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
    expect(wrapper.text()).toContain('amount is required');
  });

  it('sends expires_at as an ISO instant', async () => {
    const wrapper = mountForm();
    await fillRequiredFields(wrapper);
    await inputByLabel(wrapper, 'Expires at').setValue('2026-12-02T10:30');

    await wrapper.find('form').trigger('submit');

    const [event] = wrapper.emitted('submit')[0];
    expect(event.payload.expires_at).toBe(
      new Date('2026-12-02T10:30').toISOString()
    );
  });

  it('rejects a transaction id with non-alphanumeric characters', async () => {
    const wrapper = mountForm();
    await fillRequiredFields(wrapper);
    await inputByLabel(wrapper, 'Transaction ID').setValue('E2E-WA-1');

    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
    expect(wrapper.text()).toContain('letters and numbers');
  });

  it('submits an alphanumeric transaction id', async () => {
    const wrapper = mountForm();
    await fillRequiredFields(wrapper);
    await inputByLabel(wrapper, 'Transaction ID').setValue('E2E123');

    await wrapper.find('form').trigger('submit');

    const [event] = wrapper.emitted('submit')[0];
    expect(event.payload.txid).toBe('E2E123');
  });

  it('rejects a receiver city longer than the backend limit', async () => {
    const wrapper = mountForm();
    await fillRequiredFields(wrapper);
    await inputByLabel(wrapper, 'Receiver city').setValue(
      'CidadeMuitoLongaAqui'
    );

    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
    expect(wrapper.text()).toContain('at most 15 characters');
  });

  it('hides the receiver and status fields from a member', () => {
    const wrapper = mountForm({}, { isAdmin: false });

    const labels = wrapper.findAll('label').map(el => el.text().trim());
    expect(labels).not.toContain('Pix key');
    expect(labels).not.toContain('Receiver name');
    expect(labels).not.toContain('Status');
  });

  it('blocks a member from submitting until the account receiver is configured', async () => {
    const wrapper = mountForm(
      { receiver: { configured: false } },
      { isAdmin: false }
    );
    await inputByLabel(wrapper, 'Amount').setValue('150');

    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
  });

  it('offers to keep the first receiver as the account default', async () => {
    const wrapper = mountForm({ receiver: { configured: false } });
    await fillRequiredFields(wrapper);

    await wrapper.find('form').trigger('submit');

    const [event] = wrapper.emitted('submit')[0];
    expect(event.receiver).toEqual({
      pix_key: 'qa@acme.inc',
      receiver_name: 'Aurora Ambientes',
      receiver_city: 'SAO PAULO',
    });
  });

  it('keeps the receiver out when one is already configured', async () => {
    const wrapper = mountForm();
    await fillRequiredFields(wrapper);

    await wrapper.find('form').trigger('submit');

    expect(wrapper.find('input[type="checkbox"]').exists()).toBe(false);
    expect(wrapper.emitted('submit')[0][0].receiver).toBeNull();
  });

  describe('with a saved receiver', () => {
    const saved = {
      configured: true,
      pixKey: 'paula@atelie.test',
      receiverName: 'Paula Ficticia',
      receiverCity: 'BELO HORIZONTE',
    };

    it('starts a new charge with the saved key, name and city', async () => {
      const wrapper = mountForm({ receiver: saved });
      await inputByLabel(wrapper, 'Amount').setValue('150');

      await wrapper.find('form').trigger('submit');

      const [{ payload }] = wrapper.emitted('submit')[0];
      expect(payload).toMatchObject({
        pix_key: 'paula@atelie.test',
        receiver_name: 'Paula Ficticia',
        receiver_city: 'BELO HORIZONTE',
      });
    });

    it('fills in a receiver that loads after the form opens, keeping typed values', async () => {
      const wrapper = mountForm({ receiver: {} });
      await inputByLabel(wrapper, 'Pix key').setValue('outra@chave.test');

      await wrapper.setProps({ receiver: saved });

      expect(inputByLabel(wrapper, 'Pix key').element.value).toBe(
        'outra@chave.test'
      );
      expect(inputByLabel(wrapper, 'Receiver name').element.value).toBe(
        'Paula Ficticia'
      );
    });

    it('keeps the charge’s own receiver when editing', () => {
      const wrapper = mountForm({
        receiver: saved,
        charge: { id: 9, amount: 10, pixKey: 'antiga@chave.test' },
      });

      expect(inputByLabel(wrapper, 'Pix key').element.value).toBe(
        'antiga@chave.test'
      );
      expect(inputByLabel(wrapper, 'Receiver city').element.value).toBe('');
    });
  });
});
