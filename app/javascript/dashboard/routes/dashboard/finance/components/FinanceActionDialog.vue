<script setup>
import { computed, reactive, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useRevealErrors } from 'dashboard/composables/useRevealErrors';
import { useFinanceTransactionsStore } from 'dashboard/stores/finance/transactions';
import { toMoneyParam } from 'dashboard/helper/money';
import {
  formatFinanceCurrency,
  newIdempotencyKey,
  todayIsoDate,
} from 'dashboard/helper/finance/constants';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';

// The steps of an entry that move or undo money: confirm it, refund it, cancel it or put it
// back to planned. Each says what will happen before it happens.
const emit = defineEmits(['done']);

const ACTIONS = ['settle', 'refund', 'cancel', 'reopen'];
const REASON_MAX_LENGTH = 255;

const { t } = useI18n();
const { touch, reveal, attempt, reset } = useRevealErrors();
const store = useFinanceTransactionsStore();

const dialogRef = ref(null);
const action = ref(ACTIONS[0]);
const transaction = ref(null);
const isSaving = ref(false);
const form = reactive({ date: '', amount: '', reason: '' });
let idempotencyKey = '';

const currency = computed(() => transaction.value?.financeAccount?.currency);
const copyKey = computed(() => {
  const side = transaction.value?.kind === 'expense' ? 'EXPENSE' : 'INCOME';
  return `FINANCE.ACTIONS.${action.value.toUpperCase()}.${side}`;
});
const description = computed(() =>
  t(`${copyKey.value}.DESCRIPTION`, {
    amount: formatFinanceCurrency(transaction.value?.amount, currency.value),
    name: transaction.value?.description || `#${transaction.value?.id ?? ''}`,
  })
);

const hasDate = computed(() => ['settle', 'refund'].includes(action.value));
const balance = computed(
  () =>
    (Number(transaction.value?.amount) || 0) -
    (Number(transaction.value?.refundedAmount) || 0)
);
const needsReason = computed(
  () =>
    action.value === 'refund' ||
    (action.value !== 'settle' && Boolean(transaction.value?.everConfirmed))
);

const dateError = computed(() => {
  if (!hasDate.value) return '';
  if (!form.date) return t('FINANCE.TRANSACTIONS.FORM.REQUIRED_PAID_ON');
  return form.date > todayIsoDate()
    ? t('FINANCE.TRANSACTIONS.FORM.FUTURE_PAID_ON')
    : '';
});
const amountError = computed(() => {
  if (action.value !== 'refund') return '';
  if (!(Number(form.amount) > 0))
    return t('FINANCE.TRANSACTIONS.FORM.INVALID_AMOUNT');
  // Compared in cents: 100 - 70.1 is not 29.9 in floating point.
  return Math.round(Number(form.amount) * 100) > Math.round(balance.value * 100)
    ? t('FINANCE.ACTIONS.ABOVE_BALANCE', {
        amount: formatFinanceCurrency(balance.value, currency.value),
      })
    : '';
});
const reasonError = computed(() =>
  needsReason.value && !form.reason.trim()
    ? t('FINANCE.TRANSACTIONS.FORM.REQUIRED_REASON')
    : ''
);

const open = (nextAction, entry) => {
  action.value = nextAction;
  transaction.value = entry;
  Object.assign(form, {
    date: todayIsoDate(),
    amount: nextAction === 'refund' ? balance.value.toFixed(2) : '',
    reason: '',
  });
  idempotencyKey = newIdempotencyKey();
  reset();
  dialogRef.value?.open();
};

const STATUS_BY_ACTION = {
  settle: 'paid',
  cancel: 'canceled',
  reopen: 'planned',
};

const save = () => {
  const { id, lockVersion } = transaction.value;
  const reason = form.reason.trim();
  if (action.value === 'refund')
    return store.refund(id, {
      amount: toMoneyParam(form.amount),
      paid_on: form.date,
      reason,
      idempotency_key: idempotencyKey,
    });
  return store.update(id, {
    finance_transaction: {
      status: STATUS_BY_ACTION[action.value],
      lock_version: lockVersion,
      ...(hasDate.value ? { paid_on: form.date } : {}),
      ...(needsReason.value ? { change_reason: reason } : {}),
    },
  });
};

const confirm = async () => {
  if (isSaving.value) return;
  attempt();
  if (dateError.value || amountError.value || reasonError.value) return;
  isSaving.value = true;
  try {
    await save();
    dialogRef.value?.close();
    emit('done', { action: action.value, transaction: transaction.value });
  } catch (error) {
    useAlert(error.message || t('FINANCE.TRANSACTIONS.SAVE_ERROR'));
  } finally {
    isSaving.value = false;
  }
};

defineExpose({ open });
</script>

<template>
  <Dialog
    ref="dialogRef"
    width="md"
    :type="action === 'cancel' ? 'alert' : 'edit'"
    :title="t(`${copyKey}.TITLE`)"
    :description="description"
    :confirm-button-label="t(`${copyKey}.CONFIRM`)"
    :cancel-button-label="t('FINANCE.ACTIONS.BACK')"
    :is-loading="isSaving"
    @confirm="confirm"
  >
    <div
      v-if="hasDate || needsReason"
      class="flex flex-col gap-4"
      data-test="finance-action-fields"
    >
      <MoneyInput
        v-if="action === 'refund'"
        v-model="form.amount"
        :currency="currency || 'BRL'"
        :label="t('FINANCE.ACTIONS.REFUND_AMOUNT')"
        :message="reveal('amount', amountError)"
        :message-type="reveal('amount', amountError) ? 'error' : 'info'"
        @blur="touch('amount')"
      />
      <Input
        v-if="hasDate"
        v-model="form.date"
        type="date"
        :max="todayIsoDate()"
        :label="t(`${copyKey}.DATE`)"
        :message="reveal('date', dateError)"
        :message-type="reveal('date', dateError) ? 'error' : 'info'"
        @blur="touch('date')"
      />
      <Input
        v-if="needsReason"
        v-model="form.reason"
        :label="t('FINANCE.TRANSACTIONS.FORM.REASON')"
        :placeholder="t('FINANCE.TRANSACTIONS.FORM.REASON_PLACEHOLDER')"
        :maxlength="REASON_MAX_LENGTH"
        :message="
          reveal('reason', reasonError) ||
          t('FINANCE.TRANSACTIONS.FORM.REASON_HINT')
        "
        :message-type="reveal('reason', reasonError) ? 'error' : 'info'"
        @blur="touch('reason')"
      />
    </div>
  </Dialog>
</template>
