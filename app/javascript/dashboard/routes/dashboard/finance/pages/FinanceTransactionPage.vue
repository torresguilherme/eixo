<script setup>
import { ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import camelcaseKeys from 'camelcase-keys';
import FinanceTransactionsAPI from 'dashboard/api/finance/transactions';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import {
  formatFinanceCurrency,
  formatFinanceDate,
} from 'dashboard/helper/finance/constants';
import { formatDealDateTime } from 'dashboard/helper/crm/dealFormatters';
import Button from 'dashboard/components-next/button/Button.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import FinanceStatusBadge from '../components/FinanceStatusBadge.vue';
import FinanceKindBadge from '../components/FinanceKindBadge.vue';
import FinanceTransactionHistory from '../components/FinanceTransactionHistory.vue';

const { t } = useI18n();
const { accountId, accountScopedRoute, route } = useAccount();
const { run, isPending } = useAbortableRequest();
const transaction = ref(null);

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
              {{ transaction.description }}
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
            <FinanceStatusBadge :status="transaction.status" />
          </div>
        </div>
        <dl class="grid grid-cols-2 gap-4 mt-4 mb-0 sm:grid-cols-3">
          <div v-if="transaction.financeAccount?.name">
            <dt class="text-xs text-n-slate-11">
              {{ t('FINANCE.TRANSACTIONS.FORM.ACCOUNT') }}
            </dt>
            <dd class="mb-0 text-sm break-words text-n-slate-12">
              {{ transaction.financeAccount.name }}
            </dd>
          </div>
          <div>
            <dt class="text-xs text-n-slate-11">
              {{ t('FINANCE.TRANSACTION_DETAIL.DUE_DATE') }}
            </dt>
            <dd class="mb-0 text-sm text-n-slate-12">
              {{ formatFinanceDate(transaction.dueDate) }}
            </dd>
          </div>
          <div v-if="transaction.paidAt">
            <dt class="text-xs text-n-slate-11">
              {{ t('FINANCE.TRANSACTION_DETAIL.PAID_AT') }}
            </dt>
            <dd class="mb-0 text-sm text-n-slate-12">
              {{ formatDealDateTime(transaction.paidAt) }}
            </dd>
          </div>
        </dl>
        <router-link
          v-if="transaction.deal?.id"
          class="inline-flex items-center min-h-9 gap-2 mt-4 text-sm font-medium text-n-blue-11 hover:underline"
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
        <FinanceTransactionHistory
          :transaction-id="transaction.id"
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
  </ModulePageLayout>
</template>
