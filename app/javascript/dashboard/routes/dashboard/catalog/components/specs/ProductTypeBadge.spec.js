import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import ProductTypeBadge from '../ProductTypeBadge.vue';

withFullI18n();

describe('ProductTypeBadge', () => {
  it.each([
    ['product', 'Product', 'bg-n-label-color'],
    ['service', 'Service', 'bg-n-blue-2'],
    ['digital', 'Digital', 'bg-n-iris-2'],
    ['input', 'Input', 'bg-n-amber-2'],
    ['kit', 'Kit', 'bg-n-teal-2'],
  ])(
    'renders the %s type with its label and color',
    (type, label, colorClass) => {
      const wrapper = mount(ProductTypeBadge, { props: { type } });

      expect(wrapper.text()).toContain(label);
      expect(wrapper.classes()).toContain(colorClass);
    }
  );

  it('falls back to the product label for an unknown type', () => {
    const wrapper = mount(ProductTypeBadge, { props: { type: 'unknown' } });

    expect(wrapper.text()).toContain('Product');
    expect(wrapper.classes()).toContain('bg-n-label-color');
  });
});
