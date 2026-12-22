import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import CalendarEventForm from '../CalendarEventForm.vue';

withFullI18n();

const mountForm = (props = {}) =>
  mount(CalendarEventForm, {
    props,
    // The relation ComboBoxes load remote options on open, which this unit test
    // does not exercise, so they are replaced with a stub.
    global: { stubs: { ComboBox: true } },
  });

const inputByLabel = (wrapper, label) => {
  const labelEl = wrapper
    .findAll('label')
    .find(element => element.text().trim() === label);
  const id = labelEl.attributes('for');
  return wrapper.find(`input#${id}`);
};

describe('CalendarEventForm', () => {
  it('does not submit without a title and start time', async () => {
    const wrapper = mountForm();

    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
  });

  it('blocks an end before the start and says so under the field', async () => {
    const wrapper = mountForm();

    await inputByLabel(wrapper, 'Title').setValue('Medição');
    await inputByLabel(wrapper, 'Starts at').setValue('2026-02-10T13:00');
    await inputByLabel(wrapper, 'Ends at').setValue('2026-02-10T12:00');
    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
    expect(wrapper.text()).toContain('The end must be after the start');
  });

  it('submits a create payload with an undefined id', async () => {
    const wrapper = mountForm();

    await inputByLabel(wrapper, 'Title').setValue('Reunião com cliente');
    await inputByLabel(wrapper, 'Starts at').setValue('2026-02-10T13:00');
    await wrapper.find('form').trigger('submit');

    const [{ payload, id }] = wrapper.emitted('submit')[0];
    expect(id).toBeUndefined();
    expect(payload.title).toBe('Reunião com cliente');
    expect(payload.kind).toBe('meeting');
    expect(payload.status).toBe('scheduled');
    expect(new Date(payload.starts_at).getTime()).toBe(
      new Date('2026-02-10T13:00').getTime()
    );
  });

  it('prefills an existing event and includes its id', async () => {
    const wrapper = mountForm({
      event: { id: 5, title: 'Retorno', startsAt: '2026-02-10T13:00:00.000Z' },
    });

    await wrapper.find('form').trigger('submit');

    const [{ payload, id }] = wrapper.emitted('submit')[0];
    expect(id).toBe(5);
    expect(payload.title).toBe('Retorno');
  });
});
