import { mount, flushPromises } from '@vue/test-utils';
import AutoDealToggle from '../AutoDealToggle.vue';

const api = vi.hoisted(() => ({
  get: vi.fn(),
  create: vi.fn(),
  update: vi.fn(),
}));
vi.mock('dashboard/api/automation', () => ({ default: api }));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));

const pipeline = {
  id: 1,
  name: 'Vendas',
  pipelineStages: [
    { id: 11, stageType: 'open' },
    { id: 12, stageType: 'won' },
  ],
};

const SwitchStub = {
  props: ['modelValue', 'disabled'],
  emits: ['update:modelValue'],
  template:
    '<button :data-on="modelValue" @click="$emit(\'update:modelValue\', !modelValue)" />',
};

const mountToggle = () =>
  mount(AutoDealToggle, {
    props: { pipeline },
    global: { stubs: { Switch: SwitchStub } },
  });

const rule = overrides => ({
  id: 3,
  event_name: 'conversation_created',
  active: true,
  actions: [{ action_name: 'create_deal', action_params: [11] }],
  ...overrides,
});

describe('AutoDealToggle', () => {
  beforeEach(() => Object.values(api).forEach(fn => fn.mockReset()));

  it('is on when an active rule creates deals in this pipeline', async () => {
    api.get.mockResolvedValue({ data: { payload: [rule()] } });
    const wrapper = mountToggle();
    await flushPromises();
    expect(wrapper.find('button').attributes('data-on')).toBe('true');
  });

  it('ignores rules for other pipelines', async () => {
    api.get.mockResolvedValue({
      data: {
        payload: [
          rule({
            actions: [{ action_name: 'create_deal', action_params: [99] }],
          }),
        ],
      },
    });
    const wrapper = mountToggle();
    await flushPromises();
    expect(wrapper.find('button').attributes('data-on')).toBe('false');
  });

  it('creates the rule in the first open stage when turned on', async () => {
    api.get.mockResolvedValue({ data: { payload: [] } });
    api.create.mockResolvedValue({ data: rule() });
    const wrapper = mountToggle();
    await flushPromises();

    await wrapper.find('button').trigger('click');
    await flushPromises();

    const [payload] = api.create.mock.calls[0];
    expect(payload).toMatchObject({
      event_name: 'conversation_created',
      active: true,
      actions: [{ action_name: 'create_deal', action_params: [11] }],
    });
    expect(wrapper.find('button').attributes('data-on')).toBe('true');
  });

  it('only deactivates the rule when turned off', async () => {
    api.get.mockResolvedValue({ data: { payload: [rule()] } });
    api.update.mockResolvedValue({
      data: { payload: rule({ active: false }) },
    });
    const wrapper = mountToggle();
    await flushPromises();

    await wrapper.find('button').trigger('click');
    await flushPromises();

    expect(api.update).toHaveBeenCalledWith(3, { active: false });
    expect(api.create).not.toHaveBeenCalled();
    expect(wrapper.find('button').attributes('data-on')).toBe('false');
  });
});
