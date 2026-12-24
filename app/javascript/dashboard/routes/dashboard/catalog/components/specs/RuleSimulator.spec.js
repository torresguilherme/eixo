import { flushPromises, mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import CommercialRulesAPI from 'dashboard/api/catalog/commercialRules';
import RuleSimulator from '../RuleSimulator.vue';

vi.mock('dashboard/api/catalog/commercialRules', () => ({
  default: { simulate: vi.fn() },
}));
withFullI18n();

const quote = {
  status: 'complete',
  lines: [
    { name: 'Chair', quantity: 10, unit_price: '14.00', amount: '140.00' },
  ],
  adjustments: [{ kind: 'fee', name: 'Cleaning', amount: '10.00' }],
  subtotal: '140.00',
  total: '150.00',
  missing: [],
  pending: [],
  optional: [{ rule_id: 5, name: 'Assembly' }],
  trace: [
    {
      rule_id: 9,
      name: 'Pix discount',
      outcome: 'not_applied',
      reason: 'payment',
      status: 'published',
    },
  ],
};
const show = () =>
  mount(RuleSimulator, {
    props: {
      productId: 1,
      products: [
        { id: 1, name: 'Chair', active: true },
        { id: 2, name: 'Old', active: false },
      ],
    },
  });
const calculate = async wrapper => {
  await wrapper.find('form').trigger('submit');
  await flushPromises();
};

describe('RuleSimulator', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    CommercialRulesAPI.simulate.mockResolvedValue({ data: quote });
  });

  it('shows the calculation of the server and why each condition counted', async () => {
    const wrapper = show();
    await calculate(wrapper);
    expect(wrapper.text()).toMatch(/Total\s*R\$\s?150.00/);
    expect(wrapper.text()).toContain('Pix discount: payment method');
    expect(wrapper.text()).not.toContain('Old');
  });

  it('calls a subtotal a subtotal', async () => {
    CommercialRulesAPI.simulate.mockResolvedValue({
      data: {
        ...quote,
        status: 'subtotal',
        total: null,
        pending: [{ code: 'no_freight', city: 'Itu' }],
      },
    });
    const wrapper = show();
    await calculate(wrapper);
    expect(wrapper.text()).toContain('Not the total yet');
    expect(wrapper.text()).toContain('No delivery registered for Itu');
    expect(wrapper.text()).not.toMatch(/Total\s*R\$/);
  });

  it('adds an optional charge only when it is chosen', async () => {
    const wrapper = show();
    await calculate(wrapper);
    await wrapper.find('input[type="checkbox"]').setValue(true);
    await flushPromises();
    expect(
      CommercialRulesAPI.simulate.mock.calls.map(([params]) => params.options)
    ).toEqual([expect.anything(), [5]]);
  });

  it('takes away a result that no longer matches the form', async () => {
    const wrapper = show();
    await calculate(wrapper);
    await wrapper.find('input[type="number"]').setValue('3');
    expect(wrapper.text()).not.toContain('150.00');
  });

  it('never sends a price', async () => {
    const wrapper = show();
    await calculate(wrapper);
    expect(
      JSON.stringify(CommercialRulesAPI.simulate.mock.calls[0][0])
    ).not.toMatch(/price|amount/);
  });
});
