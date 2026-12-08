import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import CustomSnoozeModal from '../CustomSnoozeModal.vue';

// Capture the lang object handed to vue-datepicker-next without rendering it.
const DatePickerStub = {
  name: 'DatePicker',
  props: ['lang'],
  template: '<div />',
};

const mountModal = locale => {
  withFullI18n(locale);
  return mount(CustomSnoozeModal, {
    global: { stubs: { DatePicker: DatePickerStub } },
  });
};

const pickerLang = wrapper =>
  wrapper.findComponent(DatePickerStub).props('lang');

describe('CustomSnoozeModal', () => {
  it('passes English weekday names to the picker by default', () => {
    expect(pickerLang(mountModal('en')).days[1]).toBe('Mon');
  });

  it('passes localized Brazilian Portuguese names for pt_BR', () => {
    const lang = pickerLang(mountModal('pt_BR'));
    expect(lang.days[1]).toMatch(/seg/i);
    expect(lang.months[0]).toMatch(/janeiro/i);
  });
});
