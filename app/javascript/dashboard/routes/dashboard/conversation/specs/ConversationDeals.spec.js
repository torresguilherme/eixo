import { mount, flushPromises } from '@vue/test-utils';
import ConversationDeals from '../ConversationDeals.vue';

const dealsApi = vi.hoisted(() => ({
  get: vi.fn(),
  create: vi.fn(),
  move: vi.fn(),
}));
const dealConversationsApi = vi.hoisted(() => ({ create: vi.fn() }));
const push = vi.fn();

const stages = [
  { id: 11, name: 'Novo', stageType: 'open' },
  { id: 12, name: 'Proposta', stageType: 'open' },
  { id: 13, name: 'Ganho', stageType: 'won' },
  { id: 14, name: 'Perdido', stageType: 'lost' },
];
const pipeline = { id: 1, name: 'Vendas', pipelineStages: stages };

vi.mock('dashboard/api/crm/deals', () => ({ default: dealsApi }));
vi.mock('dashboard/api/crm/dealConversations', () => ({
  default: dealConversationsApi,
}));
vi.mock('dashboard/stores/crm/pipelines', () => ({
  useCrmPipelinesStore: () => ({
    ensureLoaded: vi.fn().mockResolvedValue([pipeline]),
    getDefaultPipeline: pipeline,
    getPipeline: id => (Number(id) === 1 ? pipeline : null),
  }),
}));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
vi.mock('dashboard/composables/useAccount', () => ({
  useAccount: () => ({
    accountScopedRoute: (name, params) => ({ name, params }),
  }),
}));
vi.mock('vue-router', () => ({ useRouter: () => ({ push }) }));
vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));

const apiDeal = (overrides = {}) => ({
  id: 5,
  name: 'Implante',
  value: 1500,
  currency: 'BRL',
  status: 'open',
  pipeline_id: 1,
  pipeline_stage_id: 11,
  pipeline_stage: { id: 11, name: 'Novo' },
  updated_at: 100,
  ...overrides,
});

const mountPanel = (props = {}) =>
  mount(ConversationDeals, {
    props: { conversationId: 7, contactId: 3, contactName: 'Maria', ...props },
    global: {
      stubs: {
        Spinner: true,
        Button: {
          props: ['label'],
          emits: ['click'],
          template:
            '<button class="create" @click="$emit(\'click\')">{{ label }}</button>',
        },
      },
    },
  });

describe('ConversationDeals', () => {
  beforeEach(() => {
    Object.values(dealsApi).forEach(fn => fn.mockReset());
    dealConversationsApi.create.mockReset();
    push.mockReset();
  });

  it("lists the contact's deals with a stage picker without lost", async () => {
    dealsApi.get.mockResolvedValue({ data: { payload: [apiDeal()] } });
    const wrapper = mountPanel();
    await flushPromises();

    expect(dealsApi.get).toHaveBeenCalledWith({ contact_id: 3 });
    expect(wrapper.text()).toContain('Implante');
    const options = wrapper.findAll('option').map(option => option.text());
    expect(options).toEqual(['Novo', 'Proposta', 'Ganho']);
  });

  it('moves the deal when another stage is picked', async () => {
    dealsApi.get.mockResolvedValue({ data: { payload: [apiDeal()] } });
    dealsApi.move.mockResolvedValue({
      data: { payload: apiDeal({ pipeline_stage_id: 12 }) },
    });
    const wrapper = mountPanel();
    await flushPromises();

    await wrapper.find('select').setValue('12');
    await flushPromises();

    expect(dealsApi.move).toHaveBeenCalledWith(5, {
      pipeline_stage_id: 12,
    });
  });

  it('creates a deal for the contact and links the conversation', async () => {
    dealsApi.get.mockResolvedValue({ data: { payload: [] } });
    dealsApi.create.mockResolvedValue({
      data: { payload: apiDeal({ id: 9 }) },
    });
    dealConversationsApi.create.mockResolvedValue({});
    const wrapper = mountPanel();
    await flushPromises();
    expect(wrapper.text()).toContain('CONVERSATION_DEALS.EMPTY');

    await wrapper.find('button.create').trigger('click');
    await flushPromises();

    const [params] = dealsApi.create.mock.calls[0];
    expect(params.deal).toMatchObject({
      name: 'Maria',
      pipeline_id: 1,
      pipeline_stage_id: 11,
      contact_id: 3,
    });
    expect(dealConversationsApi.create).toHaveBeenCalledWith(9, {
      conversation_id: 7,
    });
    expect(wrapper.text()).toContain('Implante');
  });
});
