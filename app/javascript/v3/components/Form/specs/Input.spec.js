import { mount } from '@vue/test-utils';
import FormInput from '../Input.vue';

const mountInput = attrs =>
  mount(FormInput, {
    props: { name: 'title', label: 'Team name', ...attrs },
    global: { stubs: { FluentIcon: true }, mocks: { t: key => key } },
  });

describe('v3 FormInput', () => {
  it('ties the label to the field through the name', () => {
    const wrapper = mountInput();

    expect(wrapper.find('label').attributes('for')).toBe('title');
    expect(wrapper.find('input').attributes('id')).toBe('title');
  });

  it('keeps an id passed by the caller', () => {
    const wrapper = mountInput({ id: 'custom-id' });

    expect(wrapper.find('input').attributes('id')).toBe('custom-id');
  });
});
