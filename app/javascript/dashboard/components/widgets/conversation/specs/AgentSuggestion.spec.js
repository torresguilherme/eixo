import { flushPromises, mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import ConversationAPI from 'dashboard/api/conversations';
import AgentSuggestion from '../AgentSuggestion.vue';

vi.mock('dashboard/api/conversations', () => ({
  default: {
    getAgentSuggestion: vi.fn(),
    reviewAgentSuggestion: vi.fn(),
  },
}));

withFullI18n();

const ready = { id: 1, status: 'ready', content: 'Fictional reply' };
const stale = { id: 1, status: 'stale' };
const staleMessage =
  'The conversation or agent changed. Request a new suggestion.';
const response = suggestion => ({ data: { available: true, suggestion } });

describe('AgentSuggestion', () => {
  let wrapper;

  beforeEach(() => {
    ConversationAPI.getAgentSuggestion.mockResolvedValueOnce(response(ready));
    wrapper = mount(AgentSuggestion, {
      attachTo: document.body,
      props: { conversationId: 2 },
    });
  });

  afterEach(() => {
    wrapper.unmount();
  });

  it('announces an approval conflict once and restores focus to the suggestion', async () => {
    await flushPromises();
    ConversationAPI.reviewAgentSuggestion.mockRejectedValue({
      response: { status: 409 },
    });
    ConversationAPI.getAgentSuggestion.mockResolvedValue(response(stale));
    const send = wrapper
      .findAll('button')
      .find(button => button.text() === 'Send reply');
    send.element.focus();
    await send.trigger('click');
    await flushPromises();

    expect(wrapper.get('[role="alert"]').text()).toBe(staleMessage);
    expect(wrapper.get('[role="status"]').text()).toBe('');
    expect(document.activeElement).toBe(wrapper.element);
    expect(wrapper.get('button').text()).toBe('Request new suggestion');
  });

  it('says in words why a suggestion was held back', async () => {
    ConversationAPI.getAgentSuggestion.mockResolvedValue(
      response({
        id: 1,
        status: 'blocked',
        guard_codes: ['uncalculated_total'],
      })
    );
    await flushPromises();
    await wrapper.setProps({ activity: 'incoming' });
    await flushPromises();

    const details = wrapper.get('details').text();
    expect(details).toContain('total EIXO did not work out');
    expect(details).not.toContain('uncalculated_total');
  });

  it('announces a stale suggestion discovered on refresh without requiring a conflict', async () => {
    ConversationAPI.getAgentSuggestion.mockResolvedValue(response(stale));
    await flushPromises();
    await wrapper.setProps({ activity: 'incoming' });
    await flushPromises();

    expect(wrapper.find('[role="alert"]').exists()).toBe(false);
    expect(wrapper.get('[role="status"]').text()).toBe(staleMessage);
  });
});
