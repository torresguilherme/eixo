import { nextTick } from 'vue';
import { mount } from '@vue/test-utils';
import { createPinia, setActivePinia } from 'pinia';
import { withFullI18n } from 'test-i18n';
import FinanceTransactionForm from '../FinanceTransactionForm.vue';
import { useFinanceAccountsStore } from 'dashboard/stores/finance/accounts';
import { todayIsoDate } from 'dashboard/helper/finance/constants';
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

// Selects render in template order: category, then account when there is a choice.
const accountSelect = wrapper => wrapper.findAll('select')[1];
const choose = (wrapper, value) =>
  wrapper.find(`input[type="radio"][value="${value}"]`).setValue();

// The money field reads a pasted amount as written, like a person pasting "1500".
const pasteMoney = async (input, text) => {
  const event = new Event('paste', { bubbles: true, cancelable: true });
  event.clipboardData = { getData: () => text };
  input.element.dispatchEvent(event);
  await input.trigger('blur');
};

const access = vi.hoisted(() => ({ canConfirm: true }));
vi.mock('dashboard/composables/useFinanceAccess', () => ({
  useFinanceAccess: () => ({ canConfirmFinance: { value: access.canConfirm } }),
}));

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
    await wrapper.find('form').trigger('submit');

    const [{ payload }] = wrapper.emitted('submit')[0];
    expect(payload.kind).toBe('income');
    expect(payload.status).toBe('planned');
    expect(payload.amount).toBe('150.00');
    expect(payload.finance_account_id).toBe(1);
  });

  it('only offers "paid" to who may confirm payments', () => {
    const paid = wrapper => wrapper.find('input[type="radio"][value="paid"]');
    expect(paid(mountForm()).exists()).toBe(true);
    access.canConfirm = false;
    expect(paid(mountForm()).exists()).toBe(false);
    access.canConfirm = true;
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
        paidOn: '2026-02-11',
        lockVersion: 3,
      },
    });

    await wrapper.find('form').trigger('submit');

    const [{ payload, id }] = wrapper.emitted('submit')[0];
    expect(id).toBe(7);
    expect(payload.kind).toBe('expense');
    expect(payload.status).toBe('paid');
    expect(payload.amount).toBe('90.00');
    expect(payload.due_date).toBe('2026-02-10');
    expect(payload.paid_on).toBe('2026-02-11');
    expect(payload.lock_version).toBe(3);
    expect(payload).not.toHaveProperty('change_reason');
  });

  it('starts a new entry on the chosen account when there are several', async () => {
    useFinanceAccountsStore().records = [
      { id: 1, name: 'Banco Aurora' },
      { id: 2, name: 'Caixa' },
    ];
    const wrapper = mountForm();

    await pasteMoney(inputByLabel(wrapper, 'Amount'), '150');
    await accountSelect(wrapper).setValue('2');
    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')[0][0].payload.finance_account_id).toBe(2);
  });

  it('sends the same key when the same form is submitted again', async () => {
    const wrapper = mountForm();
    await pasteMoney(inputByLabel(wrapper, 'Amount'), '150');
    await wrapper.find('form').trigger('submit');
    await wrapper.find('form').trigger('submit');

    const [first, second] = wrapper.emitted('submit').map(([event]) => event);
    expect(first.payload.idempotency_key).toBeTruthy();
    expect(second.payload.idempotency_key).toBe(first.payload.idempotency_key);
  });

  it('asks when the money moved, starting on today, for a paid entry', async () => {
    const wrapper = mountForm();
    await pasteMoney(inputByLabel(wrapper, 'Amount'), '150');
    await choose(wrapper, 'paid');
    await wrapper.find('form').trigger('submit');
    expect(wrapper.emitted('submit')[0][0].payload.paid_on).toBe(
      todayIsoDate()
    );

    await inputByLabel(wrapper, 'Received on').setValue('2999-01-01');
    await wrapper.find('form').trigger('submit');
    expect(wrapper.emitted('submit')).toHaveLength(1);
  });

  it('asks why before changing an entry already confirmed', async () => {
    const wrapper = mountForm({
      transaction: {
        id: 7,
        kind: 'income',
        status: 'paid',
        amount: 90,
        financeAccountId: 1,
        paidOn: '2026-02-11',
      },
    });

    await pasteMoney(inputByLabel(wrapper, 'Amount'), '80');
    const focus = vi.spyOn(HTMLElement.prototype, 'focus');
    await wrapper.find('form').trigger('submit');
    await nextTick();
    expect(wrapper.emitted('submit')).toBeUndefined();
    expect(focus.mock.contexts.at(-1)).toBe(
      inputByLabel(wrapper, 'Reason for the change').element
    );

    await inputByLabel(wrapper, 'Reason for the change').setValue('Typo');
    await wrapper.find('form').trigger('submit');
    expect(wrapper.emitted('submit')[0][0].payload).toMatchObject({
      amount: '80.00',
      change_reason: 'Typo',
    });
  });

  it('sends only what can change on a Pix receipt', async () => {
    const wrapper = mountForm({
      transaction: {
        id: 7,
        kind: 'income',
        status: 'paid',
        amount: 90,
        financeAccountId: 1,
        paidOn: '2026-02-11',
        pixChargeId: 4,
        description: 'Pix',
      },
    });

    await inputByLabel(wrapper, 'Description').setValue('Pix da Marina');
    await wrapper.find('form').trigger('submit');

    const { payload } = wrapper.emitted('submit')[0][0];
    expect(payload.description).toBe('Pix da Marina');
    ['amount', 'status', 'kind', 'paid_on', 'deal_id'].forEach(field =>
      expect(payload).not.toHaveProperty(field)
    );
  });
});
