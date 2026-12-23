import { flushPromises, shallowMount } from '@vue/test-utils';
import { createPinia, setActivePinia } from 'pinia';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Behavior from '../Behavior.vue';

vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));

const draft = (businessDescription, metaRevision) => ({
  draft: { config: { name: 'Jota', businessDescription, settings: {} } },
  metaRevision,
});

describe('Agent behavior form', () => {
  let store;
  const open = async () => {
    const wrapper = shallowMount(Behavior, {
      props: { agent: { id: 7, name: 'Jota', settings: {} } },
    });
    await flushPromises();
    return wrapper;
  };

  beforeEach(() => {
    setActivePinia(createPinia());
    store = useAiAgentsStore();
    store.fetchDraft = vi.fn().mockResolvedValue(draft('Antes', 'r1'));
  });

  it('follows the saved version when nothing is being edited', async () => {
    const wrapper = await open();
    store.fetchDraft.mockResolvedValue(draft('Depois', 'r2'));
    await wrapper.vm.reload();
    expect(wrapper.vm.form.businessDescription).toBe('Depois');
    expect(wrapper.vm.revision).toBe('r2');
  });

  it('keeps unsaved edits when only documents changed', async () => {
    const wrapper = await open();
    wrapper.vm.form.businessDescription = 'Editando';
    store.fetchDraft.mockResolvedValue(draft('Antes', 'r2'));
    await wrapper.vm.reload();
    expect(wrapper.vm.form.businessDescription).toBe('Editando');
    expect(wrapper.vm.revision).toBe('r2');
  });

  it('leaves the conflict to the server when someone else changed it', async () => {
    const wrapper = await open();
    wrapper.vm.form.businessDescription = 'Editando';
    store.fetchDraft.mockResolvedValue(draft('De outra pessoa', 'r2'));
    await wrapper.vm.reload();
    expect(wrapper.vm.form.businessDescription).toBe('Editando');
    expect(wrapper.vm.revision).toBe('r1');
  });

  it('drops the edits when the draft is discarded', async () => {
    const wrapper = await open();
    wrapper.vm.form.businessDescription = 'Editando';
    await wrapper.vm.reload({ discardEdits: true });
    expect(wrapper.vm.form.businessDescription).toBe('Antes');
  });
});
