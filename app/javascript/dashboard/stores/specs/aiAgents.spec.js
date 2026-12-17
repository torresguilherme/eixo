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
    saveProvider: vi.fn(),
    models: vi.fn(),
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

  it('keeps the provider from the list and after saving, without any key', async () => {
    AiAgentsAPI.get.mockResolvedValue({
      data: {
        meta: {
          api_key_configured: true,
          provider: {
            configured: true,
            provider: 'openrouter',
            key_hint: '…1234',
          },
        },
        payload: [],
      },
    });
    const store = useAiAgentsStore();
    await store.fetch();
    expect(store.provider).toMatchObject({
      provider: 'openrouter',
      keyHint: '…1234',
    });

    AiAgentsAPI.saveProvider.mockResolvedValue({
      data: {
        configured: true,
        provider: 'groq',
        model: 'llama',
        key_hint: '…9999',
      },
    });
    await store.saveProvider({ provider: 'groq', api_key: 'k' });
    expect(store.provider).toMatchObject({
      provider: 'groq',
      keyHint: '…9999',
    });
    expect(store.apiKeyConfigured).toBe(true);
  });

  it('lists models, and degrades to an empty list when it fails', async () => {
    AiAgentsAPI.models.mockResolvedValue({
      data: { status: 'ok', models: ['a'] },
    });
    const store = useAiAgentsStore();
    expect(await store.listModels({ provider: 'openrouter' })).toEqual({
      status: 'ok',
      models: ['a'],
    });

    AiAgentsAPI.models.mockRejectedValue(new Error('down'));
    expect(await store.listModels({ provider: 'openrouter' })).toEqual({
      status: 'unavailable',
      models: [],
    });
  });

  it('sends the test memory back untouched and reads the diagnostics', async () => {
    const memory = {
      facts: { name: { value: 'Ana', status: 'confirmed', updated_at: 'x' } },
      state: { introduced_at: 'y' },
    };
    AiAgentsAPI.preview.mockResolvedValue({
      data: {
        payload: {
          reply: 'Oi, Ana!',
          handoff: false,
          handoff_reason: '',
          memory,
          diagnostics: { calls: 1, input_tokens: 120, changed_facts: ['name'] },
        },
      },
    });
    const store = useAiAgentsStore();

    const result = await store.preview(
      { inboxId: 4, settings: { emojiMode: 'never' } },
      [{ role: 'user', content: 'Oi' }],
      memory
    );

    expect(AiAgentsAPI.preview).toHaveBeenCalledWith(
      expect.objectContaining({ settings: { emoji_mode: 'never' } }),
      [{ role: 'user', content: 'Oi' }],
      memory
    );
    expect(result.memory).toBe(memory);
    expect(result.diagnostics).toEqual({
      calls: 1,
      inputTokens: 120,
      changedFacts: ['name'],
    });
  });
});
