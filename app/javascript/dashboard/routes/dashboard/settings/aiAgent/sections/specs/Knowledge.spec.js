import { flushPromises, shallowMount } from '@vue/test-utils';
import { createPinia, setActivePinia } from 'pinia';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Knowledge from '../Knowledge.vue';

const alert = vi.hoisted(() => vi.fn());
vi.mock('dashboard/composables', () => ({ useAlert: alert }));
vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));

const source = { id: 3, name: 'Garantia', kind: 'text', active: true };

describe('Agent knowledge base', () => {
  let store;
  const open = async () => {
    const wrapper = shallowMount(Knowledge, {
      props: { agent: { id: 7, name: 'Lia' } },
      global: {
        stubs: {
          Dialog: {
            template: '<div />',
            methods: { open: vi.fn(), close: vi.fn() },
          },
        },
      },
    });
    await flushPromises();
    return wrapper;
  };

  beforeEach(() => {
    vi.clearAllMocks();
    setActivePinia(createPinia());
    store = useAiAgentsStore();
    store.fetchKnowledgeSources = vi
      .fn()
      .mockResolvedValue({ sources: [source], meta: {} });
  });

  it('says why a file was refused and lets the person try again', async () => {
    const wrapper = await open();
    store.createKnowledgeSource = vi
      .fn()
      .mockRejectedValue(new Error('Limite atingido'));
    await wrapper.vm.upload([new File(['x'], 'tabela.csv')]);

    expect(alert).toHaveBeenCalledWith('Limite atingido');
    expect(wrapper.vm.uploading).toBe(false);
  });

  it('deletes a source only after the confirmation', async () => {
    const wrapper = await open();
    store.destroyKnowledgeSource = vi.fn().mockResolvedValue(true);
    wrapper.vm.onAction({ action: 'delete' }, source);
    expect(store.destroyKnowledgeSource).not.toHaveBeenCalled();

    await wrapper.vm.remove();
    expect(store.destroyKnowledgeSource).toHaveBeenCalledWith(7, 3);
  });
});
