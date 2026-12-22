import { mount } from '@vue/test-utils';
import TextArea from '../TextArea.vue';

describe('TextArea', () => {
  it('links its label to the field even without an id', () => {
    const wrapper = mount(TextArea, { props: { label: 'Descrição' } });
    const label = wrapper.find('label');
    const field = wrapper.find('textarea');

    expect(field.attributes('id')).toBeTruthy();
    expect(label.attributes('for')).toBe(field.attributes('id'));
  });

  it('keeps the id it is given', () => {
    const wrapper = mount(TextArea, { props: { label: 'Notas', id: 'notes' } });

    expect(wrapper.find('textarea').attributes('id')).toBe('notes');
    expect(wrapper.find('label').attributes('for')).toBe('notes');
  });

  it('describes the field with its error message', () => {
    const wrapper = mount(TextArea, {
      props: { label: 'Notas', message: 'Obrigatório', messageType: 'error' },
    });
    const field = wrapper.find('textarea');
    const message = wrapper.find(`#${field.attributes('aria-describedby')}`);

    expect(message.text()).toBe('Obrigatório');
    expect(field.attributes('aria-invalid')).toBe('true');
  });
});
