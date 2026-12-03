import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import ConsultationForm from '../ConsultationForm.vue';

withFullI18n();

const mountForm = (props = {}) =>
  mount(ConsultationForm, {
    props,
    // The contact ComboBox loads remote options, which this unit test does not
    // exercise, so it is replaced with a stub.
    global: { stubs: { ComboBox: true } },
  });

describe('ConsultationForm', () => {
  it('does not submit without a contact and date', async () => {
    const wrapper = mountForm();

    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
  });

  it('submits the payload for an existing consultation', async () => {
    const wrapper = mountForm({
      consultation: {
        id: 9,
        contactId: 3,
        status: 'scheduled',
        scheduledAt: '2026-02-10T13:00:00.000Z',
      },
    });

    await wrapper.find('form').trigger('submit');

    const [{ payload, id }] = wrapper.emitted('submit')[0];
    expect(id).toBe(9);
    expect(payload.contact_id).toBe(3);
    expect(payload.status).toBe('scheduled');
    expect(new Date(payload.scheduled_at).getTime()).toBe(
      new Date('2026-02-10T13:00:00.000Z').getTime()
    );
  });
});
