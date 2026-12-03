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

  it('emits add with the stage when the footer button is clicked', async () => {
    const wrapper = mountColumn();

    await wrapper.find('button').trigger('click');

    expect(wrapper.emitted('add')).toEqual([[stage]]);
  });
});
