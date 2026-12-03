import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import CalendarEventKindBadge from '../CalendarEventKindBadge.vue';

withFullI18n();

describe('CalendarEventKindBadge', () => {
  it.each([
    ['meeting', 'Meeting', 'bg-n-blue-2'],
    ['task', 'Task', 'bg-n-iris-2'],
    ['reminder', 'Reminder', 'bg-n-amber-2'],
  ])(
    'renders the %s kind with its label and color',
    (kind, label, colorClass) => {
      const wrapper = mount(CalendarEventKindBadge, { props: { kind } });

      expect(wrapper.text()).toContain(label);
      expect(wrapper.classes()).toContain(colorClass);
    }
  );

  it('falls back to the meeting label for an unknown kind', () => {
    const wrapper = mount(CalendarEventKindBadge, {
      props: { kind: 'unknown' },
    });

    expect(wrapper.text()).toContain('Meeting');
    expect(wrapper.classes()).toContain('bg-n-label-color');
  });
});
