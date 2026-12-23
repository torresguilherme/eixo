import { mount } from '@vue/test-utils';
import MoneyInput from '../MoneyInput.vue';

vi.mock('shared/composables/useLocale', () => ({
  useLocale: () => ({ resolvedLocale: { value: 'pt-BR' } }),
}));

const mountInput = (props = {}) => {
  const wrapper = mount(MoneyInput, {
    attachTo: document.body,
    props: {
      modelValue: '',
      'onUpdate:modelValue': value => wrapper.setProps({ modelValue: value }),
      ...props,
    },
  });
  return wrapper;
};

const beforeInput = async (
  wrapper,
  inputType,
  data = null,
  dataTransfer = null
) => {
  const event = new InputEvent('beforeinput', {
    inputType,
    data,
    cancelable: true,
    bubbles: true,
  });
  if (dataTransfer)
    Object.defineProperty(event, 'dataTransfer', { value: dataTransfer });
  wrapper.find('input').element.dispatchEvent(event);
  await wrapper.vm.$nextTick();
  return event;
};

const typeDigits = async (wrapper, digits) => {
  // eslint-disable-next-line no-restricted-syntax
  for (const digit of digits) {
    // eslint-disable-next-line no-await-in-loop
    await beforeInput(wrapper, 'insertText', digit);
  }
};

const shown = wrapper =>
  wrapper.find('input').element.value.replace(/\s/g, ' ');

describe('MoneyInput', () => {
  it('fills from the cents up as digits are typed', async () => {
    const wrapper = mountInput();
    await typeDigits(wrapper, '1');
    expect(wrapper.props('modelValue')).toBe('0.01');
    await typeDigits(wrapper, '23456');
    expect(wrapper.props('modelValue')).toBe('1234.56');
    expect(shown(wrapper)).toBe('R$ 1.234,56');
    wrapper.unmount();
  });

  it('cancels the browser edit and refuses letters', async () => {
    const wrapper = mountInput({ modelValue: '10.00' });
    const event = await beforeInput(wrapper, 'insertText', 'a');
    expect(event.defaultPrevented).toBe(true);
    expect(wrapper.props('modelValue')).toBe('10.00');
    wrapper.unmount();
  });

  it('drops the last digit on backspace and empties on the last one', async () => {
    const wrapper = mountInput({ modelValue: '1.23' });
    await beforeInput(wrapper, 'deleteContentBackward');
    expect(wrapper.props('modelValue')).toBe('0.12');
    await beforeInput(wrapper, 'deleteContentBackward');
    await beforeInput(wrapper, 'deleteContentBackward');
    expect(wrapper.props('modelValue')).toBe('');
    wrapper.unmount();
  });

  it.each([
    ['1500', '1500.00'],
    ['1500,5', '1500.50'],
    ['1.500,50', '1500.50'],
    ['R$ 1.500,00', '1500.00'],
  ])('reads a pasted %s as %s', async (text, expected) => {
    const wrapper = mountInput();
    const transfer = { getData: () => text };
    await beforeInput(wrapper, 'insertFromPaste', null, transfer);
    expect(wrapper.props('modelValue')).toBe(expected);
    wrapper.unmount();
  });

  it('shows an amount that came from the API as a number', () => {
    const wrapper = mountInput({ modelValue: 1500.5 });
    expect(shown(wrapper)).toBe('R$ 1.500,50');
    wrapper.unmount();
  });

  it('formats another currency in the same language', () => {
    const wrapper = mountInput({ modelValue: '1500.5', currency: 'USD' });
    expect(shown(wrapper)).toBe('US$ 1.500,50');
    wrapper.unmount();
  });

  it('does not accept a value above the limit', async () => {
    const wrapper = mountInput({ modelValue: '999999999999.99' });
    await typeDigits(wrapper, '9');
    expect(wrapper.props('modelValue')).toBe('999999999999.99');
    wrapper.unmount();
  });

  describe('hint about filling from the cents', () => {
    const hint = wrapper => wrapper.find('p[id$="-hint"]');

    it('shows only while the field has focus and the amount is small', async () => {
      const wrapper = mountInput();
      expect(hint(wrapper).exists()).toBe(false);

      await wrapper.find('input').trigger('focus');
      expect(hint(wrapper).exists()).toBe(true);
      expect(wrapper.find('input').attributes('aria-describedby')).toBe(
        hint(wrapper).attributes('id')
      );

      await wrapper.setProps({ modelValue: '1500.00' });
      expect(hint(wrapper).exists()).toBe(false);

      await wrapper.setProps({ modelValue: '15.00' });
      expect(hint(wrapper).exists()).toBe(true);
      await wrapper.find('input').trigger('blur');
      expect(hint(wrapper).exists()).toBe(false);
    });

    it('gives way to an error and to currencies without cents', async () => {
      const failing = mountInput({ message: 'Informe o valor' });
      await failing.find('input').trigger('focus');
      expect(hint(failing).exists()).toBe(false);

      const yen = mountInput({ currency: 'JPY' });
      await yen.find('input').trigger('focus');
      expect(hint(yen).exists()).toBe(false);
    });
  });
});
