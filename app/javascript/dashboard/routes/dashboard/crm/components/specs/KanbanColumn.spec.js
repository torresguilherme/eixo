import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import KanbanColumn from '../KanbanColumn.vue';

withFullI18n();

const stage = { id: 1, name: 'Qualify', color: '#123456' };

const mountColumn = (props = {}) =>
  mount(KanbanColumn, {
    props: { stage, count: 2, total: 350, currency: 'USD', ...props },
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

  it('emits add with the stage when the footer button is clicked', async () => {
    const wrapper = mountColumn();

    await wrapper.find('button').trigger('click');

    expect(wrapper.emitted('add')).toEqual([[stage]]);
  });

  it('shows the true column total when provided', () => {
    const wrapper = mountColumn({ count: 5, totalCount: 30 });

    expect(wrapper.text()).toContain('30');
  });

  it('renders a load more button that emits load-more with the stage', async () => {
    const wrapper = mountColumn({ hasMore: true });

    await wrapper.findAll('button')[0].trigger('click');

    expect(wrapper.emitted('load-more')).toEqual([[stage]]);
  });

  it('renders a retry button that re-emits load-more on error', async () => {
    const wrapper = mountColumn({ hasMore: false, hasError: true });

    await wrapper.findAll('button')[0].trigger('click');

    expect(wrapper.emitted('load-more')).toEqual([[stage]]);
  });

  it('does not render load more controls by default', () => {
    const wrapper = mountColumn();

    expect(wrapper.findAll('button')).toHaveLength(1);
  });
});
