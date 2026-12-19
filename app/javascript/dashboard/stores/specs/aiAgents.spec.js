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
    showDraft: vi.fn(),
    saveDraft: vi.fn(),
    discardDraft: vi.fn(),
    publish: vi.fn(),
    versions: vi.fn(),
    showVersion: vi.fn(),
    restoreVersion: vi.fn(),
    createChannel: vi.fn(),
    updateChannel: vi.fn(),
    destroyChannel: vi.fn(),
    getSettings: vi.fn(),
    setPaused: vi.fn(),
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

  it('asks create to keep the first version as a draft when onboarding', async () => {
    AiAgentsAPI.create.mockResolvedValue({
      data: { payload: { id: 9, inbox_id: 4, enabled: false } },
    });
    const store = useAiAgentsStore();

    await store.save({ inboxId: 4, enabled: false, draft: true, name: 'Lia' });

    expect(AiAgentsAPI.create).toHaveBeenCalledWith({
      ai_agent: expect.objectContaining({
        inbox_id: 4,
        enabled: false,
        name: 'Lia',
      }),
      draft: true,
    });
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
      memory,
      {}
    );
    expect(result.memory).toBe(memory);
    expect(result.diagnostics).toEqual({
      calls: 1,
      inputTokens: 120,
      changedFacts: ['name'],
    });
  });

  it('reads the draft and whether it is behind the published version', async () => {
    AiAgentsAPI.showDraft.mockResolvedValue({
      data: {
        payload: {
          number: null,
          status: 'draft',
          config: { name: 'Lia', settings: { tone: 'formal' } },
          changes: [
            { field: 'settings.tone', before: 'friendly', after: 'formal' },
          ],
        },
        meta: { published_number: 3 },
      },
    });
    const store = useAiAgentsStore();

    const result = await store.fetchDraft(7);

    expect(AiAgentsAPI.showDraft).toHaveBeenCalledWith(7);
    expect(result.publishedNumber).toBe(3);
    expect(result.draft.changes).toEqual([
      { field: 'settings.tone', before: 'friendly', after: 'formal' },
    ]);
  });

  it('saves the draft with snake_case keys inside a draft envelope', async () => {
    AiAgentsAPI.saveDraft.mockResolvedValue({
      data: { payload: { status: 'draft', config: {} }, meta: {} },
    });
    const store = useAiAgentsStore();

    await store.saveDraft(
      7,
      {
        businessDescription: 'Padaria',
        settings: { replyLength: 'medium' },
      },
      'reviewed'
    );

    expect(AiAgentsAPI.saveDraft).toHaveBeenCalledWith(
      7,
      { business_description: 'Padaria', settings: { reply_length: 'medium' } },
      'reviewed'
    );
  });

  it('publishes and replaces the agent with the published one', async () => {
    AiAgentsAPI.get.mockResolvedValue({
      data: { meta: {}, payload: [{ id: 7, enabled: true, name: 'Lia' }] },
    });
    AiAgentsAPI.publish.mockResolvedValue({
      data: { payload: { id: 7, enabled: true, name: 'Lia Bia' } },
    });
    const store = useAiAgentsStore();
    await store.fetch();

    const saved = await store.publish(7, 'ajuste de tom', 'reviewed');

    expect(AiAgentsAPI.publish).toHaveBeenCalledWith(
      7,
      'ajuste de tom',
      'reviewed'
    );
    expect(saved.name).toBe('Lia Bia');
    expect(store.getAgents).toEqual([
      expect.objectContaining({ id: 7, name: 'Lia Bia' }),
    ]);
  });

  it('reads versions and restores one as a draft', async () => {
    AiAgentsAPI.versions.mockResolvedValue({
      data: { payload: [{ id: 1, number: 2, note: 'preços' }] },
    });
    AiAgentsAPI.restoreVersion.mockResolvedValue({
      data: {
        payload: { status: 'draft', config: {} },
        meta: { published_number: 2 },
      },
    });
    const store = useAiAgentsStore();

    expect(await store.fetchVersions(7)).toEqual([
      { id: 1, number: 2, note: 'preços' },
    ]);
    const result = await store.restoreVersion(7, 1);
    expect(AiAgentsAPI.restoreVersion).toHaveBeenCalledWith(7, 1);
    expect(result.publishedNumber).toBe(2);
  });

  it('attaches, updates and detaches a channel in the list', async () => {
    AiAgentsAPI.get.mockResolvedValue({
      data: { meta: {}, payload: [{ id: 7, channels: [] }] },
    });
    AiAgentsAPI.createChannel.mockResolvedValue({
      data: { payload: { id: 11, inbox_id: 4, mode: 'auto' } },
    });
    AiAgentsAPI.updateChannel.mockResolvedValue({
      data: { payload: { id: 11, inbox_id: 4, mode: 'off' } },
    });
    AiAgentsAPI.destroyChannel.mockResolvedValue({ data: {} });
    const store = useAiAgentsStore();
    await store.fetch();

    await store.createChannel(7, { inbox_id: 4 });
    expect(store.getAgents[0].channels).toEqual([
      expect.objectContaining({ id: 11, mode: 'auto' }),
    ]);

    await store.updateChannel(7, 11, { mode: 'off' });
    expect(store.getAgents[0].channels).toEqual([
      expect.objectContaining({ id: 11, mode: 'off' }),
    ]);

    await store.destroyChannel(7, 11);
    expect(store.getAgents[0].channels).toEqual([]);
  });

  it('reads the emergency pause and toggles it', async () => {
    AiAgentsAPI.getSettings.mockResolvedValue({
      data: { payload: { paused: false, paused_at: null, paused_by: null } },
    });
    AiAgentsAPI.setPaused.mockResolvedValue({
      data: { payload: { paused: true, paused_at: 100, paused_by: 'Ana' } },
    });
    const store = useAiAgentsStore();

    await store.fetchSettings();
    expect(store.settings.paused).toBe(false);

    await store.setPaused(true);
    expect(AiAgentsAPI.setPaused).toHaveBeenCalledWith(true);
    expect(store.settings).toMatchObject({ paused: true, pausedBy: 'Ana' });
  });
});
