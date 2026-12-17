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
  emits: ['change'],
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
    props: { stages, deals, ...props },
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
    expect(columns[0].props('totals')).toEqual([
      { currency: 'USD', amount: 150 },
    ]);
    expect(columns[1].props('count')).toBe(1);
    expect(columns[1].props('totals')).toEqual([
      { currency: 'USD', amount: 25 },
    ]);
  });

  it('keeps a separate total per currency in a column', () => {
    const wrapper = mountBoard({
      deals: [
        { id: 10, pipelineStageId: 1, value: 100, currency: 'USD' },
        { id: 11, pipelineStageId: 1, value: 200, currency: 'BRL' },
        { id: 12, pipelineStageId: 1, value: 50, currency: 'BRL' },
      ],
    });
    const columns = wrapper.findAllComponents(KanbanColumn);

    expect(columns[0].props('totals')).toEqual([
      { currency: 'BRL', amount: 250 },
      { currency: 'USD', amount: 100 },
    ]);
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

  it('refreshes a card’s next step without requiring its stage to change', async () => {
    const wrapper = mountBoard();
    await wrapper.setProps({
      deals: [
        { ...deals[0], boardInsights: { nextTaskTitle: 'Call customer' } },
        ...deals.slice(1),
      ],
    });

    expect(
      wrapper.findAllComponents(DealCard)[0].props('deal').boardInsights
    ).toEqual({ nextTaskTitle: 'Call customer' });
  });

  it('does not save a partial column order during a review', () => {
    const wrapper = mountBoard({ isFiltered: true });
    const column = wrapper.findAllComponents({ name: 'DraggableStub' })[0];

    expect(column.attributes('sort')).toBe('false');
    column.vm.$emit('change', { moved: { element: deals[1] } });
    expect(wrapper.emitted('reorder')).toBeUndefined();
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

  it('emits reorder with the stage and its current order when cards move in place', () => {
    const wrapper = mountBoard();
    const draggables = wrapper.findAllComponents({ name: 'DraggableStub' });

    draggables[0].vm.$emit('change', { moved: { element: deals[1] } });

    expect(wrapper.emitted('reorder')[0]).toEqual([
      { stage: stages[0], dealIds: [10, 11] },
    ]);
  });

  it('emits move when a card is added to another stage', () => {
    const wrapper = mountBoard();
    const draggables = wrapper.findAllComponents({ name: 'DraggableStub' });

    draggables[1].vm.$emit('change', { added: { element: deals[0] } });

    expect(wrapper.emitted('move')[0]).toEqual([deals[0], stages[1]]);
  });

  describe('closing by drop', () => {
    const withClosed = [
      ...stages,
      { id: 3, name: 'Won', color: '#0a0', stageType: 'won' },
      { id: 4, name: 'Lost', color: '#a00', stageType: 'lost' },
    ];

    it('hides won and lost columns when showClosed is off', () => {
      const wrapper = mountBoard({ stages: withClosed, showClosed: false });
      const names = wrapper
        .findAllComponents(KanbanColumn)
        .map(column => column.props('stage').name);
      expect(names).toEqual(['Qualify', 'Proposal']);
    });

    it('keeps every column by default', () => {
      const wrapper = mountBoard({ stages: withClosed });
      expect(wrapper.findAllComponents(KanbanColumn)).toHaveLength(4);
    });

    it('emits move with the won stage when a card is dropped on its zone', async () => {
      const wrapper = mountBoard({ stages: withClosed, showClosed: false });
      const zone = wrapper
        .findAllComponents(DraggableStub)
        .find(draggable => draggable.attributes('data-stage-type') === 'won');

      await zone.vm.$emit('change', { added: { element: deals[0] } });

      expect(wrapper.emitted('move')).toEqual([[deals[0], withClosed[2]]]);
    });
  });

  it('marks a deal an automation moved, but not one dragged here', async () => {
    const wrapper = mountBoard();
    const flagged = () =>
      wrapper
        .findAllComponents(DealCard)
        .filter(card => card.props('isAutoMoved'))
        .map(card => card.props('deal').id);
    expect(flagged()).toEqual([]);

    // A drag in this board, then the store comes back with the new stage.
    const firstColumn = wrapper.findAllComponents(DraggableStub)[1];
    firstColumn.vm.$emit('change', { added: { element: deals[1] } });
    await wrapper.setProps({
      deals: deals.map(deal =>
        deal.id === 11 ? { ...deal, pipelineStageId: 2 } : deal
      ),
    });
    expect(flagged()).toEqual([]);

    // A stage change nobody dragged here (an accepted proposal).
    await wrapper.setProps({
      deals: deals.map(deal =>
        deal.id === 10 || deal.id === 11
          ? { ...deal, pipelineStageId: 2 }
          : deal
      ),
    });
    expect(flagged()).toEqual([10]);
  });
});
