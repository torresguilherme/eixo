import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import CalendarSyncBadge from '../CalendarSyncBadge.vue';

withFullI18n();

describe('CalendarSyncBadge', () => {
  it('renders the synced state when the event has a Google event id', () => {
    const wrapper = mount(CalendarSyncBadge, {
      props: { event: { googleEventId: 'evt-1' } },
    });

    expect(wrapper.text()).toContain('Synced');
    expect(wrapper.classes()).toContain('bg-n-teal-2');
  });

  it('renders the not-synced state by default', () => {
    const wrapper = mount(CalendarSyncBadge, { props: { event: {} } });

    expect(wrapper.text()).toContain('Not synced');
    expect(wrapper.classes()).toContain('bg-n-label-color');
  });

  it('renders the failure state when the event has a sync error', () => {
    const wrapper = mount(CalendarSyncBadge, {
      props: { event: { googleSyncError: 'Push failed' } },
    });

    expect(wrapper.text()).toContain('Sync failed');
    expect(wrapper.classes()).toContain('bg-n-ruby-2');
  });
});
