import { flushPromises, mount } from '@vue/test-utils';
import ConversationAPI from 'dashboard/api/conversations';
import AiAttendance from '../AiAttendance.vue';

const alert = vi.hoisted(() => vi.fn());
vi.mock('dashboard/composables', () => ({ useAlert: alert }));
vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));
vi.mock('dashboard/api/conversations', () => ({
  default: { getAiAttendance: vi.fn(), setAiAttendance: vi.fn() },
}));

const data = (state, extra = {}) => ({
  data: {
    available: true,
    state,
    agent_name: 'Jota',
    answering: true,
    resume_after_close: false,
    ...extra,
  },
});

const DropdownMenu = {
  props: ['menuItems'],
  emits: ['action'],
  template:
    '<div><button v-for="item in menuItems" :key="item.value" class="item" @click="$emit(\'action\', item)">{{ item.label }}</button><slot name="footer" /></div>',
};

const open = async response => {
  ConversationAPI.getAiAttendance.mockResolvedValue(response);
  const wrapper = mount(AiAttendance, {
    props: { conversationId: 7 },
    global: { stubs: { DropdownMenu } },
  });
  await flushPromises();
  return wrapper;
};

describe('AiAttendance', () => {
  beforeEach(() => vi.clearAllMocks());

  it('is absent where no AI agent answers', async () => {
    const wrapper = await open({ data: { available: false } });
    expect(wrapper.find('button').exists()).toBe(false);
  });

  it('offers only what changes the current state', async () => {
    const wrapper = await open(data('agent'));
    await wrapper.find('button').trigger('click');
    expect(wrapper.findAll('.item').map(item => item.text())).toEqual([
      'AI_AGENT.ATTENDANCE.TAKE_OVER',
      'AI_AGENT.ATTENDANCE.TURN_OFF',
    ]);
  });

  it('takes the conversation over and shows the state the server returned', async () => {
    const wrapper = await open(data('agent'));
    ConversationAPI.setAiAttendance.mockResolvedValue(data('team'));
    await wrapper.find('button').trigger('click');
    await wrapper.find('.item').trigger('click');
    await flushPromises();

    expect(ConversationAPI.setAiAttendance).toHaveBeenCalledWith(7, 'team');
    expect(wrapper.text()).toContain('AI_AGENT.ATTENDANCE.TEAM');
  });

  it('says it failed and reads the real state again', async () => {
    const wrapper = await open(data('agent'));
    ConversationAPI.setAiAttendance.mockRejectedValue(new Error('500'));
    await wrapper.find('button').trigger('click');
    await wrapper.find('.item').trigger('click');
    await flushPromises();

    expect(alert).toHaveBeenCalledWith('AI_AGENT.ATTENDANCE.ERROR');
    expect(ConversationAPI.getAiAttendance).toHaveBeenCalledTimes(2);
  });
});
