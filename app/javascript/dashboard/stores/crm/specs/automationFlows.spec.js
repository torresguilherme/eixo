import { setActivePinia, createPinia } from 'pinia';
import CrmAutomationFlowsAPI from 'dashboard/api/crm/automationFlows';
import { useCrmAutomationFlowsStore } from '../automationFlows';

vi.mock('dashboard/api/crm/automationFlows', () => ({
  default: {
    get: vi.fn(),
    create: vi.fn(),
    update: vi.fn(),
    delete: vi.fn(),
    simulate: vi.fn(),
  },
}));

const apiFlow = {
  id: 1,
  name: 'Welcome',
  event_name: 'deal_created',
  active: true,
  steps: [
    {
      kind: 'action',
      payload: { action_name: 'add_label', action_params: [] },
    },
  ],
};

describe('crm automationFlows store', () => {
  let store;

  beforeEach(() => {
    setActivePinia(createPinia());
    store = useCrmAutomationFlowsStore();
    vi.clearAllMocks();
  });

  it('loads and normalises flows', async () => {
    CrmAutomationFlowsAPI.get.mockResolvedValue({
      data: { payload: [apiFlow] },
    });

    await store.get();

    expect(store.getFlows).toHaveLength(1);
    expect(store.getFlowById(1).name).toBe('Welcome');
    expect(store.getUIFlags.fetchingList).toBe(false);
  });

  it('creates a flow and prepends it into the list', async () => {
    CrmAutomationFlowsAPI.create.mockResolvedValue({
      data: { payload: apiFlow },
    });

    await store.create({
      name: 'Welcome',
      eventName: 'deal_created',
      active: true,
      steps: [],
    });

    expect(CrmAutomationFlowsAPI.create).toHaveBeenCalledWith(
      expect.objectContaining({
        automation_flow: expect.objectContaining({
          event_name: 'deal_created',
        }),
      })
    );
    expect(store.getFlows).toHaveLength(1);
    expect(store.getUIFlags.creatingItem).toBe(false);
  });

  it('updates an existing flow in place', async () => {
    store.records = [{ id: 1, name: 'Old' }];
    CrmAutomationFlowsAPI.update.mockResolvedValue({
      data: { payload: apiFlow },
    });

    await store.update(1, { name: 'Welcome', eventName: 'deal_created' });

    expect(store.getFlows[0].name).toBe('Welcome');
    expect(store.getFlows).toHaveLength(1);
  });

  it('toggles the active flag through the update endpoint', async () => {
    store.records = [{ id: 1, name: 'Welcome', active: true }];
    CrmAutomationFlowsAPI.update.mockResolvedValue({
      data: { payload: { ...apiFlow, active: false } },
    });

    await store.toggle(store.getFlows[0]);

    expect(CrmAutomationFlowsAPI.update).toHaveBeenCalledWith(1, {
      automation_flow: { active: false },
    });
    expect(store.getFlowById(1).active).toBe(false);
    expect(store.getUIFlags.togglingItem).toBe(false);
  });

  it('deletes a flow from the list', async () => {
    store.records = [{ id: 1, name: 'Welcome' }];
    CrmAutomationFlowsAPI.delete.mockResolvedValue({});

    await store.delete(1);

    expect(store.getFlows).toHaveLength(0);
    expect(store.getUIFlags.deletingItem).toBe(false);
  });

  it('returns the dry-run trace from simulate', async () => {
    const trace = { status: 'completed', trace: [{ kind: 'message' }] };
    CrmAutomationFlowsAPI.simulate.mockResolvedValue({ data: trace });

    const result = await store.simulate(1, 7);

    expect(CrmAutomationFlowsAPI.simulate).toHaveBeenCalledWith(1, 7);
    expect(result).toEqual(trace);
  });
});
