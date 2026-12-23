import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import FinanceStatusBadge from '../FinanceStatusBadge.vue';

withFullI18n();

describe('FinanceStatusBadge', () => {
  it.each([
    [{ status: 'planned', kind: 'income' }, 'To receive', 'bg-n-amber-2'],
    [{ status: 'planned', kind: 'expense' }, 'To pay', 'bg-n-amber-2'],
    [{ status: 'paid', kind: 'income' }, 'Received', 'bg-n-teal-2'],
    [{ status: 'paid', kind: 'expense' }, 'Paid', 'bg-n-teal-2'],
    [{ status: 'planned', overdue: true }, 'Overdue', 'bg-n-ruby-2'],
    [{ status: 'canceled' }, 'Cancelled', 'bg-n-label-color'],
  ])('renders %o from the side of the money', (props, label, colorClass) => {
    const wrapper = mount(FinanceStatusBadge, { props });

    expect(wrapper.text()).toContain(label);
    expect(wrapper.classes()).toContain(colorClass);
  });
});
