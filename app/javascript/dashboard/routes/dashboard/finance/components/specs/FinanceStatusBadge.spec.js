import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import FinanceStatusBadge from '../FinanceStatusBadge.vue';

withFullI18n();

describe('FinanceStatusBadge', () => {
  it.each([
    ['planned', 'Planned', 'bg-n-amber-2'],
    ['paid', 'Paid', 'bg-n-teal-2'],
  ])(
    'renders the %s status with its label and color',
    (status, label, colorClass) => {
      const wrapper = mount(FinanceStatusBadge, { props: { status } });

      expect(wrapper.text()).toContain(label);
      expect(wrapper.classes()).toContain(colorClass);
    }
  );

  it('falls back to the planned label for an unknown status', () => {
    const wrapper = mount(FinanceStatusBadge, { props: { status: 'unknown' } });

    expect(wrapper.text()).toContain('Planned');
    expect(wrapper.classes()).toContain('bg-n-label-color');
  });
});
