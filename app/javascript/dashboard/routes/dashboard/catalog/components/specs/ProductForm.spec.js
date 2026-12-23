import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import ProductForm from '../ProductForm.vue';

withFullI18n();

const mountForm = (props = {}) => mount(ProductForm, { props });

const inputByLabel = (wrapper, label) => {
  const labelEl = wrapper
    .findAll('label')
    .find(element => element.text().trim() === label);
  const id = labelEl.attributes('for');
  return wrapper.find(`input#${id}`);
};

describe('ProductForm', () => {
  it('submits a create payload with an undefined id', async () => {
    const wrapper = mountForm();

    await inputByLabel(wrapper, 'Name').setValue('Mesa Aurora');
    await inputByLabel(wrapper, 'Unit').setValue('un');
    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload.id).toBeUndefined();
    expect(payload.name).toBe('Mesa Aurora');
    expect(payload.unit).toBe('un');
    expect(payload.productType).toBe('product');
    expect(payload.trackInventory).toBe(true);
    expect(payload.active).toBe(true);
  });

  it('does not submit while the required name and unit are missing', async () => {
    const wrapper = mountForm();

    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
  });

  it('waits for a blur or a save attempt before showing required errors', async () => {
    const wrapper = mountForm();
    expect(wrapper.text()).not.toContain('Product name is required');

    await wrapper.find('form').trigger('submit');

    expect(wrapper.text()).toContain('Product name is required');
    expect(wrapper.text()).toContain('Unit is required');
  });

  it('includes the id when editing an existing product', async () => {
    const wrapper = mountForm({
      product: { id: 7, name: 'Cadeira', unit: 'un' },
    });

    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload.id).toBe(7);
    expect(payload.name).toBe('Cadeira');
  });
});
