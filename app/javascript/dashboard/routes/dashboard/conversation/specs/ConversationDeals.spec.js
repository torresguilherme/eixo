import { flushPromises, mount } from '@vue/test-utils';
import { emitter } from 'shared/helpers/mitt';
import { BUS_EVENTS } from 'shared/constants/busEvents';
import ConversationDeals from '../ConversationDeals.vue';

const dealApi = vi.hoisted(() => ({ create: vi.fn(), move: vi.fn() }));
const linkApi = vi.hoisted(() => ({ create: vi.fn() }));
const pixApi = vi.hoisted(() => ({ create: vi.fn() }));
const state = vi.hoisted(() => ({
  context: {},
  refresh: vi.fn(),
  selectDeal: vi.fn(),
  fetchReceiver: vi.fn(),
  openPix: vi.fn(),
  closePix: vi.fn(),
  chat: { id: 7, meta: { assignee: { id: 4 } } },
}));

const stages = [
  { id: 11, name: 'Novo', stageType: 'open' },
  { id: 12, name: 'Proposta', stageType: 'open' },
  { id: 13, name: 'Ganho', stageType: 'won' },
  { id: 14, name: 'Perdido', stageType: 'lost' },
];

vi.mock('dashboard/api/crm/deals', () => ({ default: dealApi }));
vi.mock('dashboard/api/crm/dealConversations', () => ({ default: linkApi }));
vi.mock('dashboard/api/pix/charges', () => ({ default: pixApi }));
vi.mock('dashboard/stores/crm/pipelines', () => ({
  useCrmPipelinesStore: () => ({
    ensureLoaded: vi.fn().mockResolvedValue([]),
    getDefaultPipeline: { id: 1, pipelineStages: stages },
  }),
}));
vi.mock('dashboard/stores/pix/charges', () => ({
  usePixChargesStore: () => ({ fetchReceiver: state.fetchReceiver }),
}));
vi.mock('vuex', () => ({
  useStore: () => ({ getters: { getSelectedChat: state.chat } }),
}));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
vi.mock('dashboard/composables/useAccount', () => ({
  useAccount: () => ({
    accountId: { value: 1 },
    accountScopedRoute: (name, params) => ({ name, params }),
  }),
}));
vi.mock('dashboard/composables/crm/useCommercialContext', async () => {
  const { computed, ref } = await import('vue');
  return {
    useCommercialContext: () => {
      const context = ref(state.context);
      return {
        context,
        active: computed(() => context.value.active),
        isError: ref(false),
        isPending: ref(false),
        isSelecting: ref(false),
        refresh: state.refresh,
        selectDeal: state.selectDeal,
      };
    },
  };
});
vi.mock('vue-router', () => ({ useRouter: () => ({ push: vi.fn() }) }));
vi.mock('vue-i18n', () => ({
  useI18n: () => ({ t: key => key, locale: { value: 'pt_BR' } }),
}));

const PixChargeFormDialog = {
  emits: ['submit'],
  setup(_, { expose }) {
    expose({ open: state.openPix, close: state.closePix });
  },
  template: '<div />',
};

const mountPanel = () =>
  mount(ConversationDeals, {
    props: { conversationId: 7, contactId: 3, contactName: 'Maria' },
    global: {
      stubs: {
        CommercialNextStep: true,
        PixChargeFormDialog,
        RouterLink: true,
        Button: {
          props: ['label', 'type'],
          template:
            '<button :type="type || \'button\'" :data-label="label">{{ label }}</button>',
        },
      },
    },
  });

// The money field reads a pasted amount as written, like a person pasting "1500".
const pasteMoney = async (input, text) => {
  const event = new Event('paste', { bubbles: true, cancelable: true });
  event.clipboardData = { getData: () => text };
  input.element.dispatchEvent(event);
  await input.trigger('blur');
};

describe('ConversationDeals', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    state.chat.id = 7;
    state.context = {
      modules: { pix: true },
      deals: [],
      active: {
        deal: {
          id: 5,
          contactId: 3,
          name: 'Implante',
          value: 1500,
          currency: 'BRL',
          status: 'open',
          stage: stages[0],
        },
        stages,
        payment: {
          currency: 'BRL',
          remainingAmount: 900,
          paidAmount: 600,
          referenceSource: 'deal',
        },
      },
    };
  });

  it('moves the selected deal to another open stage', async () => {
    dealApi.move.mockResolvedValue({});
    const wrapper = mountPanel();
    const stage = wrapper.get(
      'select[aria-label="COMMERCIAL_CONTEXT.CHANGE_STAGE"]'
    );
    expect(wrapper.text()).toContain('R$ 1.500,00');
    expect(stage.findAll('option').map(option => option.text())).toEqual([
      'Novo',
      'Proposta',
    ]);

    await stage.setValue('12');
    await flushPromises();

    expect(dealApi.move).toHaveBeenCalledWith(5, { pipeline_stage_id: 12 });
    expect(state.refresh).toHaveBeenCalledOnce();
  });

  it('creates a deal and links the visible conversation number', async () => {
    state.context.active = null;
    dealApi.create.mockResolvedValue({ data: { payload: { id: 9 } } });
    linkApi.create.mockResolvedValue({});
    const wrapper = mountPanel();

    await wrapper
      .get('[data-label="CONVERSATION_DEALS.CREATE"]')
      .trigger('click');
    await flushPromises();
    expect(wrapper.get('input[type="text"]').element.value).toBe('Maria');
    await pasteMoney(wrapper.get('input[data-money-input]'), '2500');
    await wrapper.get('form').trigger('submit');
    await flushPromises();

    expect(dealApi.create).toHaveBeenCalledWith({
      deal: expect.objectContaining({
        name: 'Maria',
        value: '2500.00',
        assignee_id: 4,
        pipeline_id: 1,
        pipeline_stage_id: 11,
        contact_id: 3,
      }),
    });
    expect(linkApi.create).toHaveBeenCalledWith(9, {
      conversation_display_id: 7,
    });
    expect(state.selectDeal).toHaveBeenCalledWith(9);
  });

  it('prefills the available balance and prepares a draft when the form is submitted', async () => {
    pixApi.create.mockResolvedValue({
      data: { payload: { id: 2, amount: 300, public_path: '/pix/local' } },
    });
    const emit = vi.spyOn(emitter, 'emit');
    const wrapper = mountPanel();

    await wrapper.get('[data-label="PIX.FORM.CREATE_TITLE"]').trigger('click');
    await flushPromises();
    expect(state.openPix).toHaveBeenCalledWith({
      charge: { description: 'Implante', amount: 900 },
    });
    expect(pixApi.create).not.toHaveBeenCalled();

    wrapper
      .getComponent(PixChargeFormDialog)
      .vm.$emit('submit', { payload: { amount: 300 } });
    await flushPromises();

    expect(pixApi.create).toHaveBeenCalledWith({
      pix_charge: { amount: 300, deal_id: 5, contact_id: 3 },
    });
    expect(emit).toHaveBeenCalledExactlyOnceWith(
      BUS_EVENTS.DRAFT_COMMERCIAL_REPLY,
      {
        content: 'PIX.SHARE.MESSAGE',
        conversationId: 7,
      }
    );
    emit.mockRestore();
  });
});
