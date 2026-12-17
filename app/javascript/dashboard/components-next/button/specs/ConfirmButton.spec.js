import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import ConfirmButton from '../ConfirmButton.vue';

withFullI18n();

describe('ConfirmButton', () => {
  it('puts the accessible name on the button itself', () => {
    const wrapper = mount(ConfirmButton, {
      props: { icon: 'i-lucide-trash-2' },
      attrs: { 'aria-label': 'Delete', class: 'ms-auto' },
    });

    expect(wrapper.find('button').attributes('aria-label')).toBe('Delete');
    expect(wrapper.classes()).toContain('ms-auto');
  });

  it('says in words what the second click does, then emits on it', async () => {
    const wrapper = mount(ConfirmButton, {
      props: { icon: 'i-lucide-trash-2' },
    });

    await wrapper.find('button').trigger('click');
    expect(wrapper.text()).toContain('Confirm');
    expect(wrapper.emitted('click')).toBeUndefined();

    await wrapper.find('button').trigger('click');
    expect(wrapper.emitted('click')).toHaveLength(1);
  });
});
