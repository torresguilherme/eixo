import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import CalculationList from '../CalculationList.vue';

withFullI18n();

const show = calculations =>
  mount(CalculationList, { props: { calculations } }).text();
const line = {
  name: 'Table set',
  quantity: 60,
  unit_price: '14.00',
  amount: '840.00',
};

describe('CalculationList', () => {
  it('shows each value and the total', () => {
    const text = show([
      {
        status: 'complete',
        lines: [line],
        adjustments: [{ kind: 'freight', name: 'Delivery', detail: 'free' }],
        subtotal: '840.00',
        total: '840.00',
      },
    ]);
    expect(text).toMatch(/60 × R\$\s?14.00/);
    expect(text).toContain('Free');
    expect(text).toMatch(/Total\s*R\$\s?840.00/);
  });

  it('never shows a subtotal as the total, and says what is open', () => {
    const text = show([
      {
        status: 'needs_customer',
        lines: [line],
        subtotal: '840.00',
        missing: [{ field: 'city' }],
      },
    ]);
    expect(text).toContain('Products subtotal');
    expect(text).toContain('The customer has to say: City or neighbourhood');
    expect(text).not.toMatch(/Total\s*R\$/);
  });

  it('shows nothing without calculations', () => {
    expect(show(undefined)).toBe('');
  });
});
