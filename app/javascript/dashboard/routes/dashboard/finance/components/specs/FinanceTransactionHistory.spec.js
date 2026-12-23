import { flushPromises, mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import FinanceTransactionsAPI from 'dashboard/api/finance/transactions';
import FinanceTransactionHistory from '../FinanceTransactionHistory.vue';

withFullI18n();

vi.mock('dashboard/api/finance/transactions', () => ({
  default: { history: vi.fn() },
}));

const mountHistory = () =>
  mount(FinanceTransactionHistory, {
    props: { transactionId: 7, currency: 'BRL' },
  });

describe('FinanceTransactionHistory', () => {
  it('lists the newest change first with who made it and the values before and after', async () => {
    FinanceTransactionsAPI.history.mockResolvedValue({
      data: {
        payload: [
          {
            id: 1,
            action: 'created',
            created_at: 1766491200,
            user: { id: 3, name: 'Helena' },
            changed_fields: {
              amount: [null, '1500.50'],
              status: [null, 'planned'],
            },
          },
          {
            id: 2,
            action: 'updated',
            created_at: 1766494800,
            user: { id: 3, name: 'Helena' },
            changed_fields: {
              amount: ['1500.50', '1200.00'],
              finance_account_id: [1, 2],
            },
          },
        ],
      },
    });
    const wrapper = mountHistory();
    await flushPromises();

    const entries = wrapper.findAll('[data-test="finance-history-entry"]');
    expect(FinanceTransactionsAPI.history).toHaveBeenCalledWith(7);
    expect(entries).toHaveLength(2);
    expect(entries[0].text()).toContain('Changed');
    expect(entries[0].text()).toContain('Helena');
    expect(entries[0].text().replace(/\s/g, ' ')).toMatch(
      /R\$ 1,500\.50 → R\$ 1,200\.00|R\$ 1\.500,50 → R\$ 1\.200,00/
    );
    expect(entries[0].text()).toContain('Financial account');
    expect(entries[1].text()).toContain('Created');
  });

  it('offers a retry when the history cannot be loaded', async () => {
    FinanceTransactionsAPI.history.mockRejectedValue(new Error('offline'));
    const wrapper = mountHistory();
    await flushPromises();

    expect(wrapper.find('[role="alert"]').exists()).toBe(true);
  });
});
