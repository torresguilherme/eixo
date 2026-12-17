import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import FinanceKindBadge from '../FinanceKindBadge.vue';

withFullI18n();

describe('FinanceKindBadge', () => {
  it.each([
    // The amount carries green/red; the kind badge stays neutral.
    ['income', 'Income', 'bg-n-label-color'],
    ['expense', 'Expense', 'bg-n-label-color'],
    ['both', 'Both', 'bg-n-label-color'],
  ])(
    'renders the %s kind with its label in a neutral color',
    (kind, label, colorClass) => {
      const wrapper = mount(FinanceKindBadge, { props: { kind } });

      expect(wrapper.text()).toContain(label);
      expect(wrapper.classes()).toContain(colorClass);
    }
  );

  it('falls back to the income label for an unknown kind', () => {
    const wrapper = mount(FinanceKindBadge, { props: { kind: 'unknown' } });

    expect(wrapper.text()).toContain('Income');
    expect(wrapper.classes()).toContain('bg-n-label-color');
  });
});
