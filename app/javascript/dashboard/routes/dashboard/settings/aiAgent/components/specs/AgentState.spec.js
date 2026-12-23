import { flushPromises, mount } from '@vue/test-utils';
import { createPinia, setActivePinia } from 'pinia';
import { withFullI18n } from 'test-i18n';
import AgentState from '../AgentState.vue';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';

withFullI18n();
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));

const mountState = (blockers, state = blockers[0]) =>
  mount(AgentState, {
    props: { agent: { id: 3, readiness: { state, blockers } } },
  });
const action = wrapper => wrapper.find('[data-test="agent-state-action"]');

describe('AgentState', () => {
  let store;

  beforeEach(() => {
    setActivePinia(createPinia());
    store = useAiAgentsStore();
    vi.spyOn(store, 'setPaused').mockResolvedValue({});
    vi.spyOn(store, 'save').mockResolvedValue({});
  });

  it('says it is answering only when the server says so', () => {
    const wrapper = mountState([], 'answering');

    expect(wrapper.text()).toContain('Answering customers now');
    expect(action(wrapper).exists()).toBe(false);
  });

  it('says a published agent is paused, and resumes from there', async () => {
    const wrapper = mountState(['company_paused']);

    expect(wrapper.text()).toContain('Paused: no agent is answering');
    expect(wrapper.text()).not.toContain('Answering customers now');
    await action(wrapper).trigger('click');
    expect(store.setPaused).toHaveBeenCalledWith(false);
  });

  it('turns the agent on, reviews the draft or opens the section that solves it', async () => {
    await action(mountState(['agent_off'])).trigger('click');
    await flushPromises();
    expect(store.save).toHaveBeenCalledWith({ id: 3, enabled: true });

    const draft = mountState(['unpublished', 'no_provider']);
    await action(draft).trigger('click');
    expect(draft.emitted('review')).toHaveLength(1);

    await draft.find('li button').trigger('click');
    expect(draft.emitted('goTo')).toEqual([['channels']]);
  });
});
