import { flushPromises, mount } from '@vue/test-utils';
import { createPinia, setActivePinia } from 'pinia';
import { withFullI18n } from 'test-i18n';
import FinanceActionDialog from '../FinanceActionDialog.vue';
import { useFinanceTransactionsStore } from 'dashboard/stores/finance/transactions';
import { todayIsoDate } from 'dashboard/helper/finance/constants';

withFullI18n();
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));

const DialogStub = {
  props: ['title', 'description', 'confirmButtonLabel'],
  emits: ['confirm'],
  methods: { open() {}, close() {} },
  template:
    '<div><h3>{{ title }}</h3><p>{{ description }}</p><slot /><button @click="$emit(\'confirm\')" /></div>',
};

const entry = {
  id: 9,
  kind: 'income',
  status: 'paid',
  amount: 100,
  refundedAmount: 70.1,
  description: 'Venda',
  lockVersion: 2,
  everConfirmed: true,
  financeAccount: { currency: 'BRL' },
};

describe('FinanceActionDialog', () => {
  let store;
  let wrapper;

  beforeEach(() => {
    setActivePinia(createPinia());
    store = useFinanceTransactionsStore();
    vi.spyOn(store, 'update').mockResolvedValue({});
    vi.spyOn(store, 'refund').mockResolvedValue({});
    wrapper = mount(FinanceActionDialog, {
      global: { stubs: { Dialog: DialogStub } },
    });
  });

  const open = async (action, transaction = entry) => {
    wrapper.vm.open(action, transaction);
    await flushPromises();
  };
  const confirm = async () => {
    await wrapper.find('button').trigger('click');
    await flushPromises();
  };
  const reason = () => wrapper.find('input[type="text"]:not([inputmode])');

  it('confirms a planned entry on the chosen day', async () => {
    await open('settle', { ...entry, status: 'planned', refundedAmount: 0 });
    await confirm();

    expect(store.update).toHaveBeenCalledWith(9, {
      finance_transaction: {
        status: 'paid',
        lock_version: 2,
        paid_on: todayIsoDate(),
      },
    });
    expect(wrapper.emitted('done')).toHaveLength(1);
  });

  it('refunds what is left, with a reason', async () => {
    await open('refund');
    await confirm();
    expect(store.refund).not.toHaveBeenCalled();

    await reason().setValue('Desistência');
    await confirm();
    expect(store.refund).toHaveBeenCalledWith(
      9,
      expect.objectContaining({ amount: '29.90', reason: 'Desistência' })
    );
  });

  it('asks why only when the entry was confirmed before', async () => {
    await open('cancel');
    await confirm();
    expect(store.update).not.toHaveBeenCalled();

    await open('cancel', { ...entry, status: 'planned', everConfirmed: false });
    await confirm();
    expect(store.update).toHaveBeenCalledWith(9, {
      finance_transaction: { status: 'canceled', lock_version: 2 },
    });
  });
});
