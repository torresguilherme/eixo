import { flushPromises, mount, RouterLinkStub } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import PixReceiptsAPI from 'dashboard/api/finance/pixReceipts';
import CommercialPaymentRow from '../deal-detail/CommercialPaymentRow.vue';

withFullI18n();
vi.mock('dashboard/composables/useAccount', () => ({
  useAccount: () => ({
    accountScopedRoute: (name, params) => ({ name, params }),
  }),
}));
vi.mock('dashboard/composables/useFinanceAccess', () => ({
  useFinanceAccess: () => ({ canConfirmFinance: true }),
}));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
vi.mock('dashboard/api/finance/pixReceipts', () => ({
  default: { reconcile: vi.fn() },
}));

it('shows a paid charge awaiting reconciliation, then links to the exact financial entry', async () => {
  const charge = {
    id: 4,
    amount: 130,
    status: 'paid',
    description: 'Paid quote',
  };
  PixReceiptsAPI.reconcile.mockResolvedValue({
    data: { payload: { finance_transaction_id: 99 } },
  });
  const wrapper = mount(CommercialPaymentRow, {
    props: { charge, showFinance: true },
    global: { stubs: { RouterLink: RouterLinkStub } },
  });
  expect(wrapper.text()).toContain('Awaiting reconciliation');
  await wrapper.get('button').trigger('click');
  await flushPromises();
  expect(wrapper.emitted('reconciled')).toEqual([[99]]);

  await wrapper.setProps({ charge: { ...charge, financeTransactionId: 99 } });
  expect(wrapper.text()).toContain('Recorded in Finance');
  expect(
    wrapper.findAllComponents(RouterLinkStub).map(link => link.props('to'))
  ).toContainEqual({
    name: 'finance_transaction_index',
    params: { transactionId: 99 },
  });
});
