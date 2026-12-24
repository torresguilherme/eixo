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

describe('v3 FormInput accessibility', () => {
  it('links the field to its error', () => {
    const wrapper = mountInput({ hasError: true, errorMessage: 'Required' });

    expect(wrapper.find('input').attributes('aria-invalid')).toBe('true');
    expect(wrapper.find('input').attributes('aria-describedby')).toBe(
      'title_error'
    );
    expect(wrapper.find('#title_error').text()).toBe('Required');
  });

  it('shows and hides the password without leaving the form', async () => {
    const wrapper = mountInput({ type: 'password' });
    const toggle = wrapper.find('button');

    expect(toggle.attributes('type')).toBe('button');
    expect(wrapper.find('input').attributes('type')).toBe('password');
    await toggle.trigger('click');
    expect(wrapper.find('input').attributes('type')).toBe('text');
    expect(toggle.attributes('aria-pressed')).toBe('true');
  });
});
