import { mount } from '@vue/test-utils';
import { ref } from 'vue';
import { useRouter } from 'vue-router';
import { useMapGetter } from 'dashboard/composables/store';
import { withFullI18n } from 'test-i18n';
import ConnectedChannelsSection from '../ConnectedChannelsSection.vue';

vi.mock('vue-router');
vi.mock('dashboard/composables/store');

withFullI18n();

const DAY = 24 * 60 * 60 * 1000;
const recent = new Date(Date.now() - 1 * DAY).toISOString();
const quiet = new Date(Date.now() - 30 * DAY).toISOString();

const mountSection = (inboxes = []) => {
  useMapGetter.mockReturnValue(ref(inboxes));
  return mount(ConnectedChannelsSection, {
    global: { stubs: { ChannelName: true, ChannelIcon: true } },
  });
};

// Pulls the status badge text out of a rendered row.
const statusBadge = wrapper => wrapper.find('[data-test-id="inbox-status"]');

describe('ConnectedChannelsSection', () => {
  const push = vi.fn();

  beforeEach(() => {
    useRouter.mockReturnValue({ push });
    push.mockClear();
  });

  it('renders nothing when the account has no inboxes', () => {
    const wrapper = mountSection([]);

    expect(wrapper.text()).not.toContain('Your connected channels');
  });

  it('lists the connected inboxes with their channel name and identifier', () => {
    const wrapper = mountSection([
      {
        id: 1,
        name: 'Support',
        channel_type: 'Channel::Whatsapp',
        phone_number: '+5511999999999',
        last_message_activity_at: recent,
      },
    ]);

    expect(wrapper.text()).toContain('Your connected channels');
    expect(wrapper.text()).toContain('Support');
    expect(wrapper.text()).toContain('+5511999999999');
  });

  it('marks an inbox that needs reauthorization as reconnect', () => {
    const wrapper = mountSection([
      {
        id: 2,
        name: 'Instagram',
        channel_type: 'Channel::Instagram',
        reauthorization_required: true,
      },
    ]);

    expect(wrapper.text()).toContain('Reconnect');
    expect(wrapper.text()).not.toContain('Connected');
  });

  it('marks a healthy inbox as connected', () => {
    const wrapper = mountSection([
      {
        id: 3,
        name: 'Telegram',
        channel_type: 'Channel::Telegram',
        last_message_activity_at: recent,
      },
    ]);

    expect(wrapper.text()).toContain('Connected');
    expect(wrapper.text()).not.toContain('Reconnect');
  });

  it('flags a quiet inbox with how long it has been silent', () => {
    const wrapper = mountSection([
      {
        id: 4,
        name: 'Dormant',
        channel_type: 'Channel::Whatsapp',
        last_message_activity_at: quiet,
      },
    ]);

    expect(statusBadge(wrapper).text()).toContain('No messages for 30 days');
  });

  it('navigates to the inbox settings when clicking manage', async () => {
    const wrapper = mountSection([
      {
        id: 7,
        name: 'Site',
        channel_type: 'Channel::WebWidget',
        last_message_activity_at: recent,
      },
    ]);

    await wrapper.find('button').trigger('click');

    expect(push).toHaveBeenCalledWith({
      name: 'settings_inbox_show',
      params: { inboxId: 7 },
    });
  });
});
