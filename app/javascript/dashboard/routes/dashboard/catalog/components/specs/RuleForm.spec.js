import { flushPromises, mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import RuleForm from '../RuleForm.vue';

withFullI18n();

const products = [
  { id: 1, name: 'Chair' },
  { id: 2, name: 'Table' },
];
const show = (props = {}) => mount(RuleForm, { props: { products, ...props } });
const submit = async wrapper => {
  await wrapper.find('form').trigger('submit');
  return wrapper.emitted('submit')?.at(-1)[0];
};
const discount = terms => ({ kind: 'discount', name: 'Bulk', terms });

describe('RuleForm', () => {
  it('starts by asking only for the kind', () => {
    const wrapper = show();
    expect(wrapper.findAll('select')).toHaveLength(1);
    expect(wrapper.findAll('input')).toHaveLength(0);
  });

  it('never fills in what would change a price', async () => {
    const wrapper = show();
    await wrapper.find('select').setValue('fee');
    const { terms } = await submit(wrapper);
    expect(terms).toMatchObject({ amount: '', per: '', required: '' });
  });

  it('keeps "above" apart from "from" and sends the one chosen', async () => {
    const wrapper = show({
      rule: discount({
        percent: '5',
        combine: 'sum',
        conditions: [{ field: 'subtotal', op: 'gt', value: '800.00' }],
      }),
    });
    expect(wrapper.text()).toContain('Above (the value itself does not count)');
    expect((await submit(wrapper)).terms.conditions).toEqual([
      { field: 'subtotal', op: 'gt', value: '800.00' },
    ]);
  });

  it('leaves the comparison empty when the text did not say it', async () => {
    const wrapper = show({
      rule: discount({ percent: '5', conditions: [{ field: 'subtotal' }] }),
      errors: [
        { field: 'conditions.subtotal', code: 'choose_comparison' },
        { field: 'combine', code: 'required' },
      ],
    });
    expect(wrapper.text()).toContain('Say whether the value itself counts.');
    expect(wrapper.text()).toContain('Fill in this field.');
  });

  it('does not turn an unfinished choice of products into a rule for all', async () => {
    const wrapper = show({ rule: { kind: 'price', name: 'A', terms: {} } });
    expect(await submit(wrapper)).toBeUndefined();
    expect(wrapper.text()).toContain('Fill in this field.');
  });

  it('drops the products when the condition becomes for everything', async () => {
    const wrapper = show({
      rule: discount({ percent: '5', scope: { products: [1] } }),
    });
    const target = wrapper
      .findAll('select')
      .find(select => select.element.value === 'products');
    await target.setValue('all');
    expect((await submit(wrapper)).terms.scope.products).toEqual([]);
  });

  it('sends only one of percentage and amount', async () => {
    const wrapper = show({ rule: discount({ amount: '10.00', per: 'order' }) });
    const { terms } = await submit(wrapper);
    expect(terms).toMatchObject({ amount: '10.00', percent: '' });
  });

  it('goes back to the invitation after each product or situation added', async () => {
    const wrapper = show({ rule: discount({ scope: { products: [] } }) });
    const adding = text =>
      wrapper.findAll('select').find(select => select.text().includes(text));
    const target = wrapper
      .findAll('select')
      .find(select => select.find('option[value="products"]').exists());
    await target.setValue('products');
    await adding('Table').setValue(1);
    await adding('Payment').setValue('payment');
    await flushPromises();

    expect(adding('Table').element.value).toBe('');
    expect((await submit(wrapper)).terms.scope.products).toEqual([1]);
  });
});
