import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import ConsultationStatusBadge from '../ConsultationStatusBadge.vue';

withFullI18n();

describe('ConsultationStatusBadge', () => {
  it.each([
    ['scheduled', 'Scheduled', 'bg-n-blue-2'],
    ['completed', 'Completed', 'bg-n-teal-2'],
    ['canceled', 'Canceled', 'bg-n-label-color'],
  ])(
    'renders the %s status with its label and color',
    (status, label, colorClass) => {
      const wrapper = mount(ConsultationStatusBadge, { props: { status } });

      expect(wrapper.text()).toContain(label);
      expect(wrapper.classes()).toContain(colorClass);
    }
  );

  it('falls back to the scheduled label for an unknown status', () => {
    const wrapper = mount(ConsultationStatusBadge, {
      props: { status: 'unknown' },
    });

    expect(wrapper.text()).toContain('Scheduled');
    expect(wrapper.classes()).toContain('bg-n-label-color');
  });
});
