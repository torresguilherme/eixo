import { mount } from '@vue/test-utils';
import Input from '../Input.vue';

describe('Input accessibility', () => {
  it('keeps caller-provided attributes and links only rendered field messages', async () => {
    const wrapper = mount(Input, {
      props: { id: 'catalog-name', label: 'Name' },
      attrs: {
        name: 'category_name',
        autocomplete: 'off',
        'aria-describedby': 'catalog-help catalog-name-message',
        'aria-invalid': 'false',
      },
      slots: { prefix: '<span id="catalog-help">Choose a name</span>' },
    });
    const input = wrapper.get('input');

    expect(wrapper.get('label').attributes('for')).toBe(input.attributes('id'));
    expect(input.attributes('name')).toBe('category_name');
    expect(input.attributes('autocomplete')).toBe('off');
    expect(input.attributes('aria-describedby')).toBe('catalog-help');
    expect(input.attributes('aria-invalid')).toBe('false');

    await wrapper.setProps({ message: 'Enter a name', messageType: 'error' });
    expect(input.attributes('aria-describedby')).toBe(
      'catalog-help catalog-name-message'
    );
    expect(wrapper.get('#catalog-name-message').text()).toBe('Enter a name');
    expect(input.attributes('aria-invalid')).toBe('true');

    await wrapper.setProps({ message: '', messageType: 'info' });
    expect(input.attributes('aria-describedby')).toBe('catalog-help');
    expect(input.attributes('aria-invalid')).toBe('false');
    expect(wrapper.find('#catalog-name-message').exists()).toBe(false);
  });
});
