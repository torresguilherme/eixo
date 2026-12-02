import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import PixChargeForm from '../PixChargeForm.vue';

withFullI18n();

const mountForm = (props = {}) =>
  mount(PixChargeForm, {
    props,
    // ComboBox loads remote options on open, which this unit test does not
    // exercise, so it is replaced with a stub.
    global: { stubs: { ComboBox: true } },
  });

const inputByLabel = (wrapper, label) => {
  const labelEl = wrapper
    .findAll('label')
    .find(element => element.text().trim() === label);
  const id = labelEl.attributes('for');
  return wrapper.find(`input#${id}`);
};

const fillRequiredFields = async wrapper => {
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
});
