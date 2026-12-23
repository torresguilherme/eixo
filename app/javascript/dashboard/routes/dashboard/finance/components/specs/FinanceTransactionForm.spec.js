import { mount } from '@vue/test-utils';
import { createPinia, setActivePinia } from 'pinia';
import { withFullI18n } from 'test-i18n';
import FinanceTransactionForm from '../FinanceTransactionForm.vue';
import { useFinanceAccountsStore } from 'dashboard/stores/finance/accounts';
import { useFinanceCategoriesStore } from 'dashboard/stores/finance/categories';

withFullI18n();

const mountForm = (props = {}) =>
  mount(FinanceTransactionForm, {
    props,
    // ComboBox loads remote options on open, which this unit test does not
    // exercise, so it is replaced with a stub.
    global: { stubs: { ComboBox: true } },
  });

const inputByLabel = (wrapper, label) => {
  const labelEl = wrapper
    .findAll('label')
    .find(element => element.text().trim() === label);
  const id = labelEl.attributes('for');
  return wrapper.find(`input#${id}`);
};

// Selects render in template order: kind, status, account, category.
const accountSelect = wrapper => wrapper.findAll('select')[2];

// The money field reads a pasted amount as written, like a person pasting "1500".
const pasteMoney = async (input, text) => {
  const event = new Event('paste', { bubbles: true, cancelable: true });
  event.clipboardData = { getData: () => text };
  input.element.dispatchEvent(event);
  await input.trigger('blur');
};

describe('FinanceTransactionForm', () => {
  beforeEach(() => {
    setActivePinia(createPinia());
    useFinanceAccountsStore().records = [{ id: 1, name: 'Banco Aurora' }];
    useFinanceCategoriesStore().records = [
      { id: 5, name: 'Vendas', kind: 'income' },
    ];
  });

  it('submits an income transaction with the selected account', async () => {
    const wrapper = mountForm();

    await pasteMoney(inputByLabel(wrapper, 'Amount'), '150');
    await accountSelect(wrapper).setValue('1');
    await wrapper.find('form').trigger('submit');

    const [{ payload }] = wrapper.emitted('submit')[0];
    expect(payload.kind).toBe('income');
    expect(payload.status).toBe('planned');
    expect(payload.amount).toBe('150.00');
    expect(payload.finance_account_id).toBe(1);
  });

  it('starts a new entry on the only account there is', async () => {
    const wrapper = mountForm();

    await pasteMoney(inputByLabel(wrapper, 'Amount'), '150');
    await wrapper.find('form').trigger('submit');

    const [{ payload }] = wrapper.emitted('submit')[0];
    expect(payload.finance_account_id).toBe(1);
  });

  it('does not submit without an account when there are several', async () => {
    useFinanceAccountsStore().records = [
      { id: 1, name: 'Banco Aurora' },
      { id: 2, name: 'Caixa' },
    ];
    const wrapper = mountForm();

    await pasteMoney(inputByLabel(wrapper, 'Amount'), '150');
    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
  });

  it('starts a new entry on the only finance account', async () => {
    const wrapper = mountForm();

    await pasteMoney(inputByLabel(wrapper, 'Amount'), '150');
    await wrapper.find('form').trigger('submit');

    const [{ payload }] = wrapper.emitted('submit')[0];
    expect(payload.finance_account_id).toBe(1);
  });

  it('does not submit a zero or empty amount', async () => {
    const wrapper = mountForm();

    await pasteMoney(inputByLabel(wrapper, 'Amount'), '0');
    await accountSelect(wrapper).setValue('1');
    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
  });

  it('prefills an existing transaction and includes its id', async () => {
    const wrapper = mountForm({
      transaction: {
        id: 7,
        kind: 'expense',
        status: 'paid',
        amount: 90,
        financeAccountId: 1,
        dueDate: '2026-02-10',
      },
    });

    await wrapper.find('form').trigger('submit');

    const [{ payload, id }] = wrapper.emitted('submit')[0];
    expect(id).toBe(7);
    expect(payload.kind).toBe('expense');
    expect(payload.status).toBe('paid');
    expect(payload.amount).toBe('90.00');
    expect(payload.due_date).toBe('2026-02-10');
  });
});
