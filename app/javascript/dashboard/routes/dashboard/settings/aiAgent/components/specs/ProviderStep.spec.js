import { mount, flushPromises } from '@vue/test-utils';
import ProviderStep from '../ProviderStep.vue';

vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
vi.mock('vue-i18n', () => ({
  useI18n: () => ({
    t: (key, params) => (params ? `${key}:${JSON.stringify(params)}` : key),
  }),
}));

const PROVIDERS = [
  {
    id: 'openrouter',
    name: 'OpenRouter',
    defaultModel: 'openai/gpt-4.1-mini',
    keysUrl: 'https://openrouter.ai/keys',
  },
  { id: 'openai', name: 'OpenAI', defaultModel: 'gpt', keysUrl: 'x' },
  {
    id: 'anthropic',
    name: 'Anthropic (Claude)',
    defaultModel: 'claude',
    keysUrl: 'x',
  },
  { id: 'gemini', name: 'Google Gemini', defaultModel: 'gemini', keysUrl: 'x' },
  { id: 'groq', name: 'Groq', defaultModel: 'llama', keysUrl: 'x' },
  { id: 'custom', name: 'Outro', defaultModel: null, keysUrl: null },
];

const InputStub = {
  props: ['modelValue', 'label', 'type', 'placeholder'],
  emits: ['update:modelValue'],
  template:
    '<input :data-label="label" :type="type" :value="modelValue" @input="$emit(\'update:modelValue\', $event.target.value)" />',
};

const mountStep = (provider = { configured: false, providers: PROVIDERS }) => {
  const saveProvider = vi.fn().mockResolvedValue({});
  const listModels = vi.fn().mockResolvedValue({
    status: 'ok',
    models: ['anthropic/claude-sonnet-5-5'],
  });
  const wrapper = mount(ProviderStep, {
    props: { provider, saveProvider, listModels },
    global: {
      stubs: {
        StepCard: { template: '<section><slot /></section>' },
        Input: InputStub,
        Button: {
          props: ['label', 'type', 'disabled'],
          emits: ['click'],
          template:
            '<button :type="type || \'button\'" :disabled="disabled" @click="$emit(\'click\')">{{ label }}</button>',
        },
      },
    },
  });
  return { wrapper, saveProvider, listModels };
};

describe('ProviderStep', () => {
  beforeEach(() => vi.useFakeTimers());
  afterEach(() => vi.useRealTimers());

  it('starts on OpenRouter and lists the models once a key is pasted', async () => {
    const { wrapper, listModels } = mountStep();
    expect(wrapper.find('[aria-checked="true"]').text()).toContain(
      'OpenRouter'
    );

    await wrapper.find('input[type="password"]').setValue('or-key');
    vi.advanceTimersByTime(600);
    await flushPromises();

    expect(listModels).toHaveBeenCalledWith(
      expect.objectContaining({ provider: 'openrouter', api_key: 'or-key' })
    );
    expect(wrapper.text()).toContain('AI_AGENT.PROVIDER.MODELS_OK');
  });

  it('asks for an address only for a custom provider and saves it', async () => {
    const { wrapper, saveProvider } = mountStep();
    const custom = wrapper
      .findAll('[role="radio"]')
      .find(b => b.text() === 'Outro');
    await custom.trigger('click');
    await wrapper
      .find('[data-label="AI_AGENT.PROVIDER.ADDRESS"]')
      .setValue('https://ia.exemplo.com/v1');
    await wrapper.find('input[type="password"]').setValue('k');
    await wrapper.find('form').trigger('submit');
    await flushPromises();

    expect(saveProvider).toHaveBeenCalledWith({
      provider: 'custom',
      api_key: 'k',
      api_base: 'https://ia.exemplo.com/v1',
      model: undefined,
    });
  });

  it('changes only the model keeping the saved key', async () => {
    const { wrapper, saveProvider } = mountStep({
      configured: true,
      provider: 'openrouter',
      model: 'openai/gpt-4.1-mini',
      keyHint: '…1234',
      providers: PROVIDERS,
    });
    expect(wrapper.text()).toContain('AI_AGENT.PROVIDER.CONNECTED');

    await wrapper.find('button').trigger('click');
    await wrapper
      .find('[role="combobox"]')
      .setValue('anthropic/claude-sonnet-5-5');
    await wrapper.find('form').trigger('submit');
    await flushPromises();

    expect(saveProvider).toHaveBeenCalledWith({
      provider: 'openrouter',
      api_key: undefined,
      api_base: undefined,
      model: 'anthropic/claude-sonnet-5-5',
    });
  });
});
