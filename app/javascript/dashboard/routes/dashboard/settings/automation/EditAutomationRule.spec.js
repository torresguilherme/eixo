import { ref } from 'vue';
import { flushPromises, shallowMount } from '@vue/test-utils';
import EditAutomationRule from './EditAutomationRule.vue';

const formatAutomation = vi.fn(rule => ({ ...rule }));
const ensureLoaded = vi.fn();
const formOpen = vi.fn();

vi.mock('dashboard/composables/store', () => ({
  useMapGetter: () => ref([]),
}));
vi.mock('dashboard/composables/useAutomation', () => ({
  useAutomation: () => ({
    automation: ref(null),
    automationTypes: {},
    manifestCustomAttributes: vi.fn(),
  }),
}));
vi.mock('dashboard/composables/useEditableAutomation', () => ({
  useEditableAutomation: () => ({ formatAutomation }),
}));
vi.mock('dashboard/stores/crm/pipelines', () => ({
  useCrmPipelinesStore: () => ({ ensureLoaded }),
}));

const mountEdit = () =>
  shallowMount(EditAutomationRule, {
    global: {
      stubs: {
        AutomationRuleForm: {
          template: '<div />',
          methods: { open: formOpen, close: vi.fn() },
        },
      },
    },
  });

const rule = overrides => ({
  event_name: 'conversation_created',
  conditions: [],
  actions: [{ action_name: 'assign_agent', action_params: [1] }],
  ...overrides,
});

describe('EditAutomationRule', () => {
  beforeEach(() => vi.clearAllMocks());

  it('loads the pipelines before showing a deal rule', async () => {
    let resolveLoad;
    ensureLoaded.mockReturnValue(
      new Promise(resolve => {
        resolveLoad = resolve;
      })
    );
    const wrapper = mountEdit();

    wrapper.vm.open(rule({ event_name: 'deal_stage_changed' }));
    await flushPromises();
    expect(formatAutomation).not.toHaveBeenCalled();

    resolveLoad([]);
    await flushPromises();
    expect(formatAutomation).toHaveBeenCalled();
    expect(formOpen).toHaveBeenCalled();
  });

  it('loads the pipelines for a conversation rule that creates a deal', async () => {
    ensureLoaded.mockResolvedValue([]);
    const wrapper = mountEdit();

    await wrapper.vm.open(
      rule({ actions: [{ action_name: 'create_deal', action_params: [4] }] })
    );

    expect(ensureLoaded).toHaveBeenCalled();
    expect(formOpen).toHaveBeenCalled();
  });

  it('opens other rules without loading the pipelines', async () => {
    const wrapper = mountEdit();

    await wrapper.vm.open(rule());

    expect(ensureLoaded).not.toHaveBeenCalled();
    expect(formOpen).toHaveBeenCalled();
  });
});
