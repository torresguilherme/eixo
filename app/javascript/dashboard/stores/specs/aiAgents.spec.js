import { setActivePinia, createPinia } from 'pinia';
import { useAiAgentsStore } from '../aiAgents';
import AiAgentsAPI from 'dashboard/api/aiAgents';

vi.mock('dashboard/api/aiAgents', () => ({
  default: {
    get: vi.fn(),
    create: vi.fn(),
    update: vi.fn(),
    preview: vi.fn(),
    saveApiKey: vi.fn(),
  },
}));

describe('aiAgents store', () => {
  beforeEach(() => {
    setActivePinia(createPinia());
    vi.clearAllMocks();
  });

  it('loads the agents and whether the OpenAI key is set', async () => {
    AiAgentsAPI.get.mockResolvedValue({
      data: {
        meta: { api_key_configured: true },
        payload: [{ id: 1, inbox_id: 4, enabled: true, inbox_name: 'Zap' }],
      },
    });
    const store = useAiAgentsStore();

    await store.fetch();

    expect(store.apiKeyConfigured).toBe(true);
    expect(store.getAgentForInbox('4')).toMatchObject({
      id: 1,
      inboxName: 'Zap',
    });
    expect(store.getActiveAgents).toHaveLength(1);
  });

  it('creates a new agent and updates an existing one', async () => {
    AiAgentsAPI.create.mockResolvedValue({
      data: { payload: { id: 9, inbox_id: 4, enabled: false } },
    });
    AiAgentsAPI.update.mockResolvedValue({
      data: { payload: { id: 9, inbox_id: 4, enabled: true } },
    });
    const store = useAiAgentsStore();

    await store.save({ inboxId: 4, businessDescription: 'Padaria' });
    expect(AiAgentsAPI.create).toHaveBeenCalledWith({
      ai_agent: expect.objectContaining({
        inbox_id: 4,
        business_description: 'Padaria',
      }),
    });

    await store.save({ id: 9, inboxId: 4, enabled: true });
    expect(AiAgentsAPI.update).toHaveBeenCalledWith(9, expect.any(Object));
    expect(store.records).toEqual([
      expect.objectContaining({ id: 9, enabled: true }),
    ]);
  });

  it('turns API errors into readable messages', async () => {
    AiAgentsAPI.saveApiKey.mockRejectedValue({
      response: { data: { message: 'Chave inválida' } },
    });
    const store = useAiAgentsStore();

    await expect(store.saveApiKey('sk-x')).rejects.toThrow('Chave inválida');
    expect(store.apiKeyConfigured).toBe(false);
  });
});
