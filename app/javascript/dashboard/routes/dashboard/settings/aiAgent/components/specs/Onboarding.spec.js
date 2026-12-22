import { mount, flushPromises } from '@vue/test-utils';
import { setActivePinia, createPinia } from 'pinia';
import Onboarding from '../Onboarding.vue';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';

vi.mock('vue-i18n', () => ({
  useI18n: () => ({
    t: (key, params) => (params ? `${key}:${JSON.stringify(params)}` : key),
  }),
}));

const useAlert = vi.fn();
vi.mock('dashboard/composables', () => ({
  useAlert: (...args) => useAlert(...args),
}));

const DialogStub = {
  props: ['title', 'description', 'disableClose'],
  data: () => ({ isOpen: false }),
  emits: ['confirm'],
  template:
    '<form @submit.prevent="$emit(\'confirm\')"><slot v-if="isOpen" /><slot name="footer" /></form>',
  methods: {
    open() {
      this.isOpen = true;
    },
    close() {
      this.isOpen = false;
    },
  },
};

const LabelStub = (name, tag, attrs = '') => ({
  name,
  props: ['label', 'modelValue', 'options', 'placeholder', 'maxlength'],
  emits: ['update:modelValue'],
  template: `<label>${name}<${tag} ${attrs} :value="modelValue" @input="$emit('update:modelValue', $event.target.value)" /></label>`,
});

const InputStub = LabelStub('Input', 'input');
const TextAreaStub = LabelStub('TextArea', 'textarea');

const SelectStub = {
  name: 'Select',
  props: ['label', 'modelValue', 'options', 'placeholder'],
  emits: ['update:modelValue'],
  template:
    '<select @change="$emit(\'update:modelValue\', Number($event.target.value))"><option v-for="o in options" :key="o.value" :value="o.value">{{ o.label }}</option></select>',
};

const inboxes = [
  { id: 4, name: 'Zap' },
  { id: 5, name: 'Site' },
];

const mountOnboarding = () =>
  mount(Onboarding, {
    props: { inboxes },
    global: {
      stubs: {
        Dialog: DialogStub,
        Button: {
          props: ['label', 'disabled', 'isLoading'],
          emits: ['click'],
          template:
            '<button :disabled="disabled" @click="$emit(\'click\')">{{ label }}</button>',
        },
        Input: InputStub,
        TextArea: TextAreaStub,
        Select: SelectStub,
        RadioCard: { template: '<div><slot /></div>' },
        Icon: { template: '<i />' },
      },
    },
  });

const setup = async () => {
  setActivePinia(createPinia());
  useAlert.mockClear();
  const store = useAiAgentsStore();
  const wrapper = mountOnboarding();
  wrapper.vm.open();
  await flushPromises();
  await flushPromises();
  return { wrapper, store };
};

const clickButton = async (wrapper, label) => {
  const button = wrapper.findAll('button').find(node => node.text() === label);
  await button.trigger('click');
  await flushPromises();
};

describe('Onboarding', () => {
  it('saves the agent switched off, never activated by the onboarding', async () => {
    const { wrapper, store } = await setup();
    store.save = vi.fn().mockResolvedValue({ id: 9 });
    store.createKnowledgeSource = vi.fn().mockResolvedValue({ id: 1 });

    await clickButton(wrapper, 'AI_AGENT.CENTRAL.ONBOARDING.NEXT');
    await clickButton(wrapper, 'AI_AGENT.CENTRAL.ONBOARDING.NEXT');
    await clickButton(wrapper, 'AI_AGENT.CENTRAL.ONBOARDING.FINISH');

    expect(store.save).toHaveBeenCalledTimes(1);
    expect(store.save.mock.calls[0][0]).toMatchObject({
      enabled: false,
      inboxId: 4,
    });
    expect(wrapper.emitted('created')).toEqual([[{ id: 9 }]]);
  });

  it('stores the knowledge typed on the second step as a source', async () => {
    const { wrapper, store } = await setup();
    store.save = vi.fn().mockResolvedValue({ id: 9 });
    store.createKnowledgeSource = vi.fn().mockResolvedValue({ id: 1 });

    await clickButton(wrapper, 'AI_AGENT.CENTRAL.ONBOARDING.NEXT');
    const inputs = wrapper.findAll('input');
    await inputs[inputs.length - 1].setValue('Entrega e devoluções');
    const textareas = wrapper.findAll('textarea');
    await textareas[textareas.length - 1].setValue('Entregamos em 3 dias.');

    await clickButton(wrapper, 'AI_AGENT.CENTRAL.ONBOARDING.NEXT');
    await clickButton(wrapper, 'AI_AGENT.CENTRAL.ONBOARDING.FINISH');

    expect(store.createKnowledgeSource).toHaveBeenCalledWith(9, {
      kind: 'text',
      name: 'Entrega e devoluções',
      text: 'Entregamos em 3 dias.',
    });
  });

  it('does not call the API again when the save fails', async () => {
    const { wrapper, store } = await setup();
    store.save = vi.fn().mockResolvedValue(new Error('sem conexão'));
    store.createKnowledgeSource = vi.fn();

    await clickButton(wrapper, 'AI_AGENT.CENTRAL.ONBOARDING.NEXT');
    await clickButton(wrapper, 'AI_AGENT.CENTRAL.ONBOARDING.NEXT');
    await clickButton(wrapper, 'AI_AGENT.CENTRAL.ONBOARDING.FINISH');

    expect(store.createKnowledgeSource).not.toHaveBeenCalled();
    expect(wrapper.emitted('created')).toBeUndefined();
    expect(useAlert).toHaveBeenCalledWith('sem conexão');
  });

  it('builds the steps with the channel of the first inbox offered', async () => {
    const { wrapper } = await setup();

    expect(wrapper.text()).toContain(
      'AI_AGENT.CENTRAL.ONBOARDING.STEPS.IDENTITY'
    );
    expect(wrapper.text()).toContain(
      'AI_AGENT.CENTRAL.ONBOARDING.STEPS.CONNECTION'
    );
  });

  it('turns back to the previous step without saving', async () => {
    const { wrapper, store } = await setup();
    store.save = vi.fn();

    await clickButton(wrapper, 'AI_AGENT.CENTRAL.ONBOARDING.NEXT');
    await clickButton(wrapper, 'AI_AGENT.CENTRAL.ONBOARDING.BACK');

    expect(store.save).not.toHaveBeenCalled();
    expect(wrapper.text()).toContain(
      'AI_AGENT.CENTRAL.ONBOARDING.STEPS.IDENTITY'
    );
  });
});
