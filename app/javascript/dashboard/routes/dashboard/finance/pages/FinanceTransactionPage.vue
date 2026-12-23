<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import camelcaseKeys from 'camelcase-keys';
import FinanceTransactionsAPI from 'dashboard/api/finance/transactions';
import { useAlert } from 'dashboard/composables';
import { useFinanceAccess } from 'dashboard/composables/useFinanceAccess';
import { useFinanceTransactionsStore } from 'dashboard/stores/finance/transactions';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import {
  formatFinanceCurrency,
  formatFinanceDate,
  isEditable,
} from 'dashboard/helper/finance/constants';
import Button from 'dashboard/components-next/button/Button.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import FinanceStatusBadge from '../components/FinanceStatusBadge.vue';
import FinanceKindBadge from '../components/FinanceKindBadge.vue';
import FinanceActionDialog from '../components/FinanceActionDialog.vue';
import FinanceTransactionFormDialog from '../components/FinanceTransactionFormDialog.vue';
import FinanceTransactionHistory from '../components/FinanceTransactionHistory.vue';

const { t } = useI18n();
const { accountId, accountScopedRoute, route } = useAccount();
const { run, isPending } = useAbortableRequest();
const transaction = ref(null);

const { canManageFinance, canConfirmFinance, canCorrectFinance } =
  useFinanceAccess();
const store = useFinanceTransactionsStore();
const formRef = ref(null);
const actionRef = ref(null);

const isRefund = computed(() => Boolean(transaction.value?.reversalOfId));
const side = computed(() =>
  (transaction.value?.kind || 'income').toUpperCase()
);

// Who said the money moved: a person, or the Pix provider.
const confirmation = computed(() => {
  const { pixChargeId, confirmationSource, status } = transaction.value;
  if (status !== 'paid') return '';
  if (!pixChargeId) return t('FINANCE.TRANSACTION_DETAIL.CONFIRMED_MANUAL');
  const key =
    { provider: 'CONFIRMED_PROVIDER', manual: 'CONFIRMED_PIX_MANUAL' }[
      confirmationSource
    ] || 'CONFIRMED_PIX';
  return t(`FINANCE.TRANSACTION_DETAIL.${key}`);
});

const facts = computed(() => {
  const entry = transaction.value;
  const detail = key => t(`FINANCE.TRANSACTION_DETAIL.${key}`);
  return [
    [t('FINANCE.TRANSACTIONS.FORM.ACCOUNT'), entry.financeAccount?.name],
    [detail('CATEGORY'), entry.financeCategory?.name],
    [t(`FINANCE.TRANSACTIONS.FORM.CONTACT_${side.value}`), entry.contact?.name],
    [detail('DUE_DATE'), entry.dueDate && formatFinanceDate(entry.dueDate)],
    [
      detail(`PAID_AT_${side.value}`),
      entry.paidOn && formatFinanceDate(entry.paidOn),
    ],
    [detail('CONFIRMATION'), confirmation.value],
    [
      detail('REFUNDED'),
      entry.refundedAmount > 0 &&
        formatFinanceCurrency(
          entry.refundedAmount,
          entry.financeAccount?.currency
        ),
    ],
  ]
    .filter(([, value]) => value)
    .map(([label, value]) => ({ label, value }));
});

const canReopen = computed(() => {
  const { status, pixChargeId, refundedAmount } = transaction.value;
  return (
    !isRefund.value &&
    !pixChargeId &&
    status !== 'planned' &&
    !(refundedAmount > 0)
  );
});

const hasActions = computed(
  () =>
    canManageFinance.value || canConfirmFinance.value || canCorrectFinance.value
);
// Changing a confirmed entry is a correction; a planned one is a plain edit.
const canEdit = computed(
  () =>
    isEditable(transaction.value) &&
    (transaction.value.status === 'paid'
      ? canCorrectFinance.value
      : canManageFinance.value)
);
const canChangeStatus = computed(() =>
  transaction.value.everConfirmed
    ? canCorrectFinance.value
    : canManageFinance.value
);

const load = async () => {
  transaction.value = null;
  try {
    const result = await run(signal =>
      FinanceTransactionsAPI.show(route.params.transactionId, { signal })
    );
    if (result?.data.payload)
      transaction.value = camelcaseKeys(result.data.payload, { deep: true });
  } catch {
    // The empty state offers a retry for the same transaction.
  }
};

const isSaving = computed(() => store.getUIFlags.updatingItem);
const handleSubmit = async ({ payload, id }) => {
  try {
    await store.update(id, { finance_transaction: payload });
    formRef.value?.close();
    useAlert(t('FINANCE.TRANSACTIONS.UPDATE_SUCCESS'));
    load();
  } catch (error) {
    useAlert(error.message || t('FINANCE.TRANSACTIONS.SAVE_ERROR'));
  }
};

const handleActionDone = ({ action, transaction: entry }) => {
  useAlert(
    t(
      `FINANCE.ACTIONS.${action.toUpperCase()}.${entry.kind.toUpperCase()}.SUCCESS`
    )
  );
  load();
};

watch([accountId, () => route.params.transactionId], load, { immediate: true });
</script>

<template>
  <ModulePageLayout :title="t('FINANCE.TRANSACTION_DETAIL.TITLE')">
    <template #actions>
      <router-link
        :to="accountScopedRoute('finance_overview_index')"
        class="inline-flex items-center min-h-9 gap-2 text-sm font-medium text-n-blue-11 hover:underline"
      >
        {{ t('FINANCE.TRANSACTION_DETAIL.BACK') }}
      </router-link>
    </template>
    <div v-if="isPending" class="flex justify-center py-12" aria-busy="true">
      <Spinner />
    </div>
    <div v-else-if="transaction" class="max-w-4xl px-4 py-6 mx-auto sm:px-6">
      <article class="p-5 border rounded-lg border-n-weak">
        <div
          class="flex flex-wrap items-start justify-between gap-3 pb-4 border-b border-n-weak"
        >
          <div class="min-w-0">
            <h2 class="mb-1 text-lg font-medium break-words text-n-slate-12">
              {{ transaction.description || `#${transaction.id}` }}
            </h2>
            <p class="mb-0 text-2xl font-semibold tabular-nums text-n-slate-12">
              {{
                formatFinanceCurrency(
                  transaction.amount,
                  transaction.financeAccount?.currency
                )
              }}
            </p>
          </div>
          <div class="flex flex-wrap items-center gap-2">
            <FinanceKindBadge :kind="transaction.kind" />
            <WootLabel
              v-if="isRefund"
              compact
              :label="t('FINANCE.TRANSACTIONS.REFUND_BADGE')"
            />
            <FinanceStatusBadge
              :status="transaction.status"
              :kind="transaction.kind"
              :overdue="transaction.overdue"
            />
          </div>
        </div>
        <dl class="grid grid-cols-2 gap-4 mt-4 mb-0 sm:grid-cols-3">
          <div v-for="fact in facts" :key="fact.label">
            <dt class="text-xs text-n-slate-11">{{ fact.label }}</dt>
            <dd class="mb-0 text-sm break-words tabular-nums text-n-slate-12">
              {{ fact.value }}
            </dd>
          </div>
        </dl>
        <div v-if="transaction.notes" class="mt-4">
          <h3 class="mb-1 text-xs font-normal text-n-slate-11">
            {{ t('FINANCE.TRANSACTION_DETAIL.NOTES') }}
          </h3>
          <p
            class="mb-0 text-sm break-words whitespace-pre-line text-n-slate-12"
          >
            {{ transaction.notes }}
          </p>
        </div>
        <div v-if="transaction.refunds?.length" class="mt-4">
          <h3 class="mb-1 text-xs font-normal text-n-slate-11">
            {{ t('FINANCE.TRANSACTION_DETAIL.REFUNDS') }}
          </h3>
          <ul class="p-0 m-0 list-none">
            <li v-for="refund in transaction.refunds" :key="refund.id">
              <router-link
                class="inline-flex items-center gap-2 text-sm min-h-9 tabular-nums text-n-blue-11 hover:underline"
                :to="
                  accountScopedRoute('finance_transaction_index', {
                    transactionId: refund.id,
                  })
                "
              >
                {{
                  formatFinanceCurrency(
                    refund.amount,
                    transaction.financeAccount?.currency
                  )
                }}
                <span class="text-n-slate-11">
                  {{ formatFinanceDate(refund.paidOn) }}
                </span>
                <FinanceStatusBadge
                  v-if="refund.status === 'canceled'"
                  :status="refund.status"
                />
              </router-link>
            </li>
          </ul>
        </div>
        <div
          v-if="hasActions"
          class="flex flex-wrap gap-2 mt-5"
          data-test="finance-entry-actions"
        >
          <Button
            v-if="canConfirmFinance && transaction.status === 'planned'"
            size="sm"
            color="blue"
            icon="i-lucide-check"
            :label="t(`FINANCE.ACTIONS.SETTLE.${side}.TITLE`)"
            @click="actionRef?.open('settle', transaction)"
          />
          <Button
            v-if="canEdit"
            size="sm"
            color="slate"
            variant="outline"
            icon="i-lucide-pencil"
            :label="t('FINANCE.COMMON.EDIT')"
            @click="formRef?.open({ transaction })"
          />
          <Button
            v-if="canCorrectFinance && transaction.refundable"
            size="sm"
            color="slate"
            variant="outline"
            icon="i-lucide-undo-2"
            :label="t('FINANCE.TRANSACTION_DETAIL.REFUND')"
            @click="actionRef?.open('refund', transaction)"
          />
          <Button
            v-if="canChangeStatus && canReopen"
            size="sm"
            color="slate"
            variant="ghost"
            :label="t(`FINANCE.ACTIONS.REOPEN.${side}.TITLE`)"
            @click="actionRef?.open('reopen', transaction)"
          />
          <Button
            v-if="canChangeStatus && transaction.cancelable"
            size="sm"
            color="ruby"
            variant="ghost"
            :label="t('FINANCE.TRANSACTION_DETAIL.CANCEL')"
            @click="actionRef?.open('cancel', transaction)"
          />
        </div>
        <router-link
          v-if="transaction.deal?.id"
          class="flex items-center w-fit min-h-9 gap-2 mt-4 text-sm font-medium text-n-blue-11 hover:underline"
          :to="
            accountScopedRoute(
              'crm_deal_detail_index',
              { dealId: transaction.deal.id },
              { tab: 'commercial' }
            )
          "
        >
          {{ transaction.deal.name }}
          <span class="i-lucide-arrow-up-right size-4" />
        </router-link>
        <router-link
          v-if="isRefund"
          class="flex items-center w-fit min-h-9 gap-2 mt-4 text-sm font-medium text-n-blue-11 hover:underline"
          :to="
            accountScopedRoute('finance_transaction_index', {
              transactionId: transaction.reversalOfId,
            })
          "
        >
          {{ t('FINANCE.TRANSACTION_DETAIL.OPEN_ORIGINAL') }}
          <span class="i-lucide-arrow-up-right size-4" />
        </router-link>
        <FinanceTransactionHistory
          :transaction-id="transaction.id"
          :version="transaction.lockVersion"
          :currency="transaction.financeAccount?.currency"
        />
      </article>
    </div>
    <div v-else class="flex flex-wrap items-center justify-center gap-3 p-6">
      <p class="mb-0 text-sm text-n-ruby-11" role="alert">
        {{ t('FINANCE.TRANSACTION_DETAIL.LOAD_ERROR') }}
      </p>
      <Button
        size="sm"
        variant="ghost"
        :label="t('FINANCE.PIX_RECEIPTS.RETRY')"
        @click="load"
      />
    </div>
    <FinanceTransactionFormDialog
      ref="formRef"
      :is-submitting="isSaving"
      @submit="handleSubmit"
    />
    <FinanceActionDialog ref="actionRef" @done="handleActionDone" />
  </ModulePageLayout>
</template>
