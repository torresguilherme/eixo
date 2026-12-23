import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import KanbanColumn from '../KanbanColumn.vue';

withFullI18n();

const stage = { id: 1, name: 'Qualify', color: '#123456' };

const mountColumn = (props = {}) =>
  mount(KanbanColumn, {
    props: {
      stage,
      count: 2,
      totals: [{ currency: 'USD', amount: 350 }],
      ...props,
    },
    slots: { default: '<div class="deal-slot">deal</div>' },
  });

// The money field reads a pasted amount as written, like a person pasting "1500".
const pasteMoney = async (input, text) => {
  const event = new Event('paste', { bubbles: true, cancelable: true });
  event.clipboardData = { getData: () => text };
  input.element.dispatchEvent(event);
  await input.trigger('blur');
};

describe('KanbanColumn', () => {
  it('renders the stage header, deal count and column total', () => {
    const wrapper = mountColumn();

    expect(wrapper.text()).toContain('Qualify');
    expect(wrapper.text()).toContain('2');
    expect(wrapper.text()).toContain('350');
    expect(wrapper.find('.deal-slot').exists()).toBe(true);
  });

  it('shows a separate total for each currency', () => {
    const wrapper = mountColumn({
      totals: [
        { currency: 'BRL', amount: 250 },
        { currency: 'USD', amount: 100 },
      ],
    });

    expect(wrapper.text()).toContain('250');
    expect(wrapper.text()).toContain('100');
    expect(wrapper.text()).toContain('·');
  });

  it('opens the quick add form from the column header and emits quickAdd', async () => {
    const wrapper = mountColumn();

    await wrapper.find('[data-test="column-add"]').trigger('click');
    const inputs = wrapper.findAll('form input');
    expect(inputs).toHaveLength(2);

    await inputs[0].setValue('Implante Maria');
    await pasteMoney(inputs[1], '1.500,00');
    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('quickAdd')).toEqual([
      [{ stage, name: 'Implante Maria', value: '1500.00' }],
    ]);
    // The form stays open and clean for the next deal.
    expect(wrapper.find('form input').element.value).toBe('');
  });

  it('does not emit quickAdd without a name', async () => {
    const wrapper = mountColumn();

    await wrapper.find('[data-test="column-add"]').trigger('click');
    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('quickAdd')).toBeUndefined();
  });

  it('opens the full form from "more details" with the stage', async () => {
    const wrapper = mountColumn();

    await wrapper.find('[data-test="column-add"]').trigger('click');
    const buttons = wrapper.findAll('form button');
    await buttons[buttons.length - 1].trigger('click');

    expect(wrapper.emitted('add')).toEqual([[stage]]);
    expect(wrapper.find('form').exists()).toBe(false);
  });
});
