import { mount } from '@vue/test-utils';
import SendingControls from '../SendingControls.vue';

const policy = {
  daily_proactive_limit: null,
  daily_new_contact_limit: 20,
  failure_pause_threshold: 5,
  hours_enabled: false,
  hours_start: '09:00',
  hours_end: '18:00',
  hours_days: [1, 2, 3, 4, 5],
  require_consent: false,
  timezone: 'America/Sao_Paulo',
};

describe('SendingControls', () => {
  it('sends an empty limit as no limit', async () => {
    const wrapper = mount(SendingControls, { props: { policy } });
    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('save')[0][0]).toMatchObject({
      daily_proactive_limit: null,
      daily_new_contact_limit: 20,
      failure_pause_threshold: 5,
    });
  });

  it('does not save a limit that makes no sense', async () => {
    const wrapper = mount(SendingControls, { props: { policy } });
    await wrapper.findAll('input')[0].setValue('0');
    await wrapper.find('form').trigger('submit');

    expect(wrapper.text()).toContain(
      'WHATSAPP_CONNECTION.CONTROLS.LIMIT_ERROR'
    );
    expect(wrapper.emitted('save')).toBeUndefined();
  });

  it('keeps what is being typed when only the pause changes', async () => {
    const wrapper = mount(SendingControls, { props: { policy } });
    await wrapper.findAll('input')[0].setValue('30');
    await wrapper.setProps({
      policy: { ...policy, paused_at: '2026-12-24T12:00:00Z' },
    });

    expect(wrapper.findAll('input')[0].element.value).toBe('30');
  });
});
