import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import KanbanBoard from '../KanbanBoard.vue';
import KanbanColumn from '../KanbanColumn.vue';
import DealCard from '../DealCard.vue';

withFullI18n();

// Replace vuedraggable with a passthrough that still renders the scoped item
// slot, so the board layout can be asserted without exercising SortableJS.
const DraggableStub = {
  name: 'DraggableStub',
  props: ['modelValue', 'itemKey'],
  template: `
    <div>
      <slot v-for="element in modelValue" name="item" :element="element" />
      <slot name="footer" />
    </div>
  `,
};

const stages = [
  { id: 1, name: 'Qualify', color: '#111' },
  { id: 2, name: 'Proposal', color: '#222' },
];

const deals = [
  {
    id: 10,
    name: 'D1',
    pipelineStageId: 1,
    value: 100,
    status: 'open',
    currency: 'USD',
  },
  {
    id: 11,
    name: 'D2',
    pipelineStageId: 1,
    value: 50,
    status: 'open',
    currency: 'USD',
  },
  {
    id: 12,
    name: 'D3',
    pipelineStageId: 2,
    value: 25,
    status: 'open',
    currency: 'USD',
  },
];

const mountBoard = (props = {}) =>
  mount(KanbanBoard, {
    props: { stages, deals, currency: 'USD', ...props },
    global: { stubs: { Draggable: DraggableStub } },
  });

describe('KanbanBoard', () => {
  it('renders one column per stage', () => {
    const wrapper = mountBoard();

    expect(wrapper.findAllComponents(KanbanColumn)).toHaveLength(2);
    expect(wrapper.findAllComponents(DealCard)).toHaveLength(deals.length);
  });

  it('groups deals into their stage with per-column count and total', () => {
    const wrapper = mountBoard();
    const columns = wrapper.findAllComponents(KanbanColumn);

    expect(columns[0].props('count')).toBe(2);
    expect(columns[0].props('total')).toBe(150);
    expect(columns[1].props('count')).toBe(1);
    expect(columns[1].props('total')).toBe(25);
  });

  it('re-groups when the deals prop changes after a move', async () => {
    const wrapper = mountBoard();

    await wrapper.setProps({
      deals: [{ ...deals[0], pipelineStageId: 2 }, deals[1], deals[2]],
    });

    const columns = wrapper.findAllComponents(KanbanColumn);
    expect(columns[0].props('count')).toBe(1);
    expect(columns[1].props('count')).toBe(2);
  });

  it('emits deal-click when a card is clicked', async () => {
    const wrapper = mountBoard();

    await wrapper.findAllComponents(DealCard)[0].trigger('click');

    expect(wrapper.emitted('deal-click')[0]).toEqual([deals[0]]);
  });

  it('emits add-deal when a column requests a new deal', () => {
    const wrapper = mountBoard();

    wrapper.findAllComponents(KanbanColumn)[1].vm.$emit('add', stages[1]);

    expect(wrapper.emitted('add-deal')[0]).toEqual([stages[1]]);
  });

  it('passes per-column pagination state from stageMeta to each column', () => {
    const wrapper = mountBoard({
      stageMeta: {
        1: { count: 30, page: 1, hasMore: true, isLoading: false },
        2: { count: 2, page: 1, hasMore: false, isLoading: false },
      },
    });

    const columns = wrapper.findAllComponents(KanbanColumn);
    expect(columns[0].props('totalCount')).toBe(30);
    expect(columns[0].props('hasMore')).toBe(true);
    expect(columns[1].props('totalCount')).toBe(2);
    expect(columns[1].props('hasMore')).toBe(false);
  });

  it('emits load-more with the stage when a column asks for more', async () => {
    const wrapper = mountBoard({
      stageMeta: { 1: { count: 30, hasMore: true } },
    });

    await wrapper
      .findAllComponents(KanbanColumn)[0]
      .findAll('button')[0]
      .trigger('click');

    expect(wrapper.emitted('load-more')[0]).toEqual([stages[0]]);
  });
});
