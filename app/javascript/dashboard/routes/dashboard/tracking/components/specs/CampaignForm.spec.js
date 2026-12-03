import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import CampaignForm from '../CampaignForm.vue';

withFullI18n();

const mountForm = (props = {}) => mount(CampaignForm, { props });

const inputByLabel = (wrapper, label) => {
  const labelEl = wrapper
    .findAll('label')
    .find(element => element.text().trim() === label);
  const id = labelEl.attributes('for');
  return wrapper.find(`input#${id}`);
};

describe('CampaignForm', () => {
  it('submits a create payload with the defaults and an undefined id', async () => {
    const wrapper = mountForm();

    await inputByLabel(wrapper, 'Name').setValue('Black Friday');
    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload.id).toBeUndefined();
    expect(payload.name).toBe('Black Friday');
    expect(payload.provider).toBe('manual');
    expect(payload.objective).toBe('leads');
    expect(payload.status).toBe('active');
    expect(payload.currency).toBe('BRL');
    expect(payload.isPaid).toBe(false);
  });

  it('does not submit without a name', async () => {
    const wrapper = mountForm();

    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
  });

  it('includes the id when editing an existing campaign', async () => {
    const wrapper = mountForm({ campaign: { id: 3, name: 'Natal' } });

    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload.id).toBe(3);
    expect(payload.name).toBe('Natal');
  });
});
