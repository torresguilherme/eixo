import { mount } from '@vue/test-utils';
import { nextTick } from 'vue';
import { withFullI18n } from 'test-i18n';
import ComboBox from '../ComboBox.vue';

withFullI18n();

describe('ComboBox', () => {
  let wrapper;

  beforeEach(() => {
    wrapper = mount(ComboBox, {
      attachTo: document.body,
      props: { options: [{ value: 7, label: 'Daniel' }] },
    });
  });

  afterEach(() => wrapper.unmount());

  it('prevents the surrounding label from reopening the dropdown on selection', async () => {
    const trigger = wrapper.get('button');
    await trigger.trigger('click');
    const option = wrapper.get('[role="option"]');
    const click = new MouseEvent('click', { bubbles: true, cancelable: true });

    option.element.dispatchEvent(click);
    await nextTick();

    expect(click.defaultPrevented).toBe(true);
    expect(wrapper.emitted('update:modelValue')).toEqual([[7]]);
    expect(trigger.attributes('aria-expanded')).toBe('false');
    expect(document.activeElement).toBe(trigger.element);
  });

  it('closes the dropdown with Escape before the containing panel receives it', async () => {
    const trigger = wrapper.get('button');
    await trigger.trigger('click');
    const input = wrapper.get('input');
    expect(document.activeElement).toBe(input.element);
    const escape = new KeyboardEvent('keydown', {
      key: 'Escape',
      bubbles: true,
      cancelable: true,
    });

    input.element.dispatchEvent(escape);
    await nextTick();

    expect(escape.defaultPrevented).toBe(true);
    expect(trigger.attributes('aria-expanded')).toBe('false');
    expect(document.activeElement).toBe(trigger.element);
  });
});
