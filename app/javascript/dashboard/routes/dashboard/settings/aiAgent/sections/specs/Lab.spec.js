import { flushPromises, shallowMount } from '@vue/test-utils';
import { createPinia, setActivePinia } from 'pinia';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Lab from '../Lab.vue';

vi.mock('vue-i18n', () => ({
  useI18n: () => ({ t: key => key }),
}));

describe('Agent laboratory versions', () => {
  it('replaces the selected draft with the published version after publication', async () => {
    setActivePinia(createPinia());
    const store = useAiAgentsStore();
    store.fetchDraft = vi
      .fn()
      .mockResolvedValueOnce({ draft: { revision: 'draft-revision' } })
      .mockResolvedValueOnce({ draft: null });
    store.fetchVersions = vi
      .fn()
      .mockResolvedValueOnce([{ id: 1, number: 1, status: 'published' }])
      .mockResolvedValueOnce([
        { id: 2, number: 2, status: 'published' },
        { id: 1, number: 1, status: 'archived' },
      ]);

    const wrapper = shallowMount(Lab, {
      props: { agent: { id: 7, name: 'Lia' } },
    });
    await flushPromises();
    expect(wrapper.get('select').element.value).toBe('draft');

    await wrapper.vm.refreshVersions();
    expect(wrapper.get('select').element.value).toBe('2');
    expect(wrapper.find('option[value="draft"]').exists()).toBe(false);
    expect(wrapper.find('option[value="1"]').exists()).toBe(true);
  });
});
