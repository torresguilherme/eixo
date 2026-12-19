import { mount, flushPromises } from '@vue/test-utils';
import { setActivePinia, createPinia } from 'pinia';
import PublishBar from '../PublishBar.vue';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';

vi.mock('vue-i18n', () => ({
  useI18n: () => ({
    t: (key, params) => (params ? `${key}:${JSON.stringify(params)}` : key),
  }),
}));

vi.mock('dashboard/composables', () => ({
  useAlert: vi.fn(),
}));

const DialogStub = {
  props: [
    'title',
    'description',
    'confirmButtonLabel',
    'isLoading',
    'disableConfirmButton',
  ],
  data: () => ({ isOpen: false }),
  emits: ['confirm'],
  template: '<div><slot /><slot name="footer" /></div>',
  methods: {
    open() {
      this.isOpen = true;
    },
    close() {
      this.isOpen = false;
    },
  },
};

const mountBar = agent =>
  mount(PublishBar, {
    props: { agent },
    global: {
      stubs: {
        Dialog: DialogStub,
        Button: {
          props: ['label', 'isLoading'],
          emits: ['click'],
          template: '<button @click="$emit(\'click\')">{{ label }}</button>',
        },
        PublishReview: { template: '<div />' },
      },
    },
  });

const setup = async agent => {
  setActivePinia(createPinia());
  const store = useAiAgentsStore();
  return { store, agent };
};

describe('PublishBar', () => {
  it('tells the count of changes against the published version', async () => {
    const { store } = await setup();
    store.fetchDraft = vi.fn().mockResolvedValue({
      draft: { changes: [{ field: 'name' }, { field: 'settings.tone' }] },
      publishedNumber: 3,
    });

    const wrapper = mountBar({ id: 7 });
    await flushPromises();

    expect(wrapper.text()).toContain('AI_AGENT.CENTRAL.PUBLISH.PENDING');
    expect(wrapper.text()).toContain(
      'AI_AGENT.CENTRAL.PUBLISH.PENDING_HELP:{"count":2}'
    );
  });

  it('says the agent is not answering yet when the draft has no published version', async () => {
    const { store } = await setup();
    store.fetchDraft = vi.fn().mockResolvedValue({
      draft: { changes: [{ field: 'name' }] },
      publishedNumber: null,
    });

    const wrapper = mountBar({ id: 5 });
    await flushPromises();

    expect(wrapper.text()).toContain(
      'AI_AGENT.CENTRAL.PUBLISH.PENDING_FIRST_HELP:{"count":1}'
    );
    expect(wrapper.text()).not.toContain('PENDING_HELP');
  });

  it('does not let a slow earlier agent overwrite the agent on screen', async () => {
    const { store } = await setup();

    let resolveAgent7;
    store.fetchDraft = vi.fn(agentId => {
      if (agentId === 7) {
        return new Promise(resolve => {
          resolveAgent7 = () =>
            resolve({
              draft: { changes: [{ field: 'name' }] },
              publishedNumber: 1,
            });
        });
      }
      return Promise.resolve({
        draft: null,
        publishedNumber: 4,
      });
    });

    const wrapper = mountBar({ id: 7 });
    await flushPromises();

    // The user switches to agent 8 while agent 7's request is still in flight.
    await wrapper.setProps({ agent: { id: 8 } });
    await flushPromises();
    expect(wrapper.text()).toContain(
      'AI_AGENT.CENTRAL.PUBLISH.IN_USE_HELP:{"number":4}'
    );

    // The stale response for agent 7 arrives last and must be ignored.
    resolveAgent7();
    await flushPromises();
    expect(wrapper.text()).toContain(
      'AI_AGENT.CENTRAL.PUBLISH.IN_USE_HELP:{"number":4}'
    );
    expect(wrapper.text()).not.toContain('PENDING');
  });
});
