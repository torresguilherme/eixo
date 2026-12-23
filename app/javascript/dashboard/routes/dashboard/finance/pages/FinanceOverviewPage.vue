<script setup>
import {
  computed,
  onBeforeUnmount,
  onMounted,
  reactive,
  ref,
  watch,
} from 'vue';
import { useI18n } from 'vue-i18n';
import { useListLoad } from 'dashboard/composables/useListLoad';
import { breakpointsTailwind, useBreakpoints } from '@vueuse/core';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useAccount } from 'dashboard/composables/useAccount';
import { useMapGetter } from 'dashboard/composables/store';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { downloadBlobFile } from 'dashboard/helper/downloadHelper';
import { useFinanceAccountsStore } from 'dashboard/stores/finance/accounts';
import { useFinanceTransactionsStore } from 'dashboard/stores/finance/transactions';
import {
  DEFAULT_FINANCE_CURRENCY,
  FINANCE_STATUS_OPTIONS,
  FINANCE_TRANSACTION_KINDS,
  formatFinanceCurrency,
  formatFinanceDate,
} from 'dashboard/helper/finance/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import RecordTable from 'dashboard/components-next/table/RecordTable.vue';
import RecordTableActions from 'dashboard/components-next/table/RecordTableActions.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';
import PaginationFooter from 'dashboard/components-next/pagination/PaginationFooter.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import ListLoadError from 'dashboard/components-next/page/ListLoadError.vue';
import ModuleToolbar from 'dashboard/components-next/page/ModuleToolbar.vue';
import ModuleSearchField from 'dashboard/components-next/page/ModuleSearchField.vue';
import FinanceStatusBadge from '../components/FinanceStatusBadge.vue';
import FinanceKindBadge from '../components/FinanceKindBadge.vue';
import FinanceTransactionFormDialog from '../components/FinanceTransactionFormDialog.vue';
import PixReceipts from '../components/PixReceipts.vue';

const SEARCH_DEBOUNCE_MS = 300;
const TRANSACTIONS_PER_PAGE = 25;

const { t } = useI18n();
const { isPending: isLoading, loadError, load } = useListLoad();
const showTransactionColumns =
  useBreakpoints(breakpointsTailwind).greaterOrEqual('md');
const { isAdmin } = useAdmin();
const { accountId, accountScopedRoute } = useAccount();
const isFeatureEnabled = useMapGetter('accounts/isFeatureEnabledonAccount');
const showPix = computed(() =>
  isFeatureEnabled.value(accountId.value, FEATURE_FLAGS.PIX)
);

const accountsStore = useFinanceAccountsStore();
const transactionsStore = useFinanceTransactionsStore();

const formRef = ref(null);
let searchTimer = null;
const page = ref(1);
const selectedCurrency = ref('');

const filters = reactive({
  search: '',
  kind: '',
  status: '',
  financeAccountId: '',
  startDate: '',
  endDate: '',
});

// With a filter on, an empty list means "nothing matches", not "nothing yet".
const hasFilters = computed(() => Object.values(filters).some(Boolean));
// Only administrators record entries, so a member is told where entries come
// from instead of being asked to create one.
const emptySteps = computed(() =>
  isAdmin.value
    ? [
        t('FINANCE.TRANSACTIONS.EMPTY_STEP_1'),
        t('FINANCE.TRANSACTIONS.EMPTY_STEP_2'),
        t('FINANCE.TRANSACTIONS.EMPTY_STEP_3'),
      ]
    : [t('FINANCE.TRANSACTIONS.EMPTY_STEP_3')]
);

const transactions = computed(() => transactionsStore.getTransactions);
const meta = computed(() => transactionsStore.getMeta);
const summary = computed(() => transactionsStore.getSummary);
const uiFlags = computed(() => transactionsStore.getUIFlags);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);
const isExporting = computed(() => uiFlags.value.exporting);

const kindOptions = computed(() => [
  { value: '', label: t('FINANCE.TRANSACTIONS.KIND_ALL') },
  ...FINANCE_TRANSACTION_KINDS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  })),
]);

const statusOptions = computed(() => [
  { value: '', label: t('FINANCE.TRANSACTIONS.STATUS_ALL') },
  ...FINANCE_STATUS_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  })),
]);

const accountOptions = computed(() => [
  { value: '', label: t('FINANCE.TRANSACTIONS.ACCOUNT_ALL') },
  ...accountsStore.getAccounts.map(financeAccount => ({
    value: financeAccount.id,
    label: financeAccount.name,
  })),
]);

const currencyOptions = computed(() =>
  (summary.value.availableCurrencies || [])
    .filter(Boolean)
    .map(item => ({ value: item, label: item }))
);

// The totals belong to a single currency; otherwise amounts in different
// currencies would be summed together and shown as one misleading figure.
const currency = computed(
  () =>
    summary.value.currency || selectedCurrency.value || DEFAULT_FINANCE_CURRENCY
);

const incomeBreakdown = computed(() =>
  t('FINANCE.OVERVIEW.PAID_PLANNED_BREAKDOWN', {
    paid: formatFinanceCurrency(summary.value.income.paid, currency.value),
    planned: formatFinanceCurrency(
      summary.value.income.planned,
      currency.value
    ),
  })
);

const expenseBreakdown = computed(() =>
  t('FINANCE.OVERVIEW.PAID_PLANNED_BREAKDOWN', {
    paid: formatFinanceCurrency(summary.value.expense.paid, currency.value),
    planned: formatFinanceCurrency(
      summary.value.expense.planned,
      currency.value
    ),
  })
);

// The headline is the money that moved (paid in minus paid out); what is still planned
// shows below as the projection, so a forecast never reads as cash.
const realizedBalance = computed(
  () => summary.value.balance.realized ?? summary.value.balance.total
);
const balanceBreakdown = computed(() =>
  t('FINANCE.OVERVIEW.BALANCE_BREAKDOWN', {
    projected: formatFinanceCurrency(
      summary.value.balance.projected ?? summary.value.balance.total,
      currency.value
    ),
  })
);

const filterParams = () => ({
  q: filters.search.trim() || undefined,
  kind: filters.kind || undefined,
  status: filters.status || undefined,
  finance_account_id: filters.financeAccountId || undefined,
  start_date: filters.startDate || undefined,
  end_date: filters.endDate || undefined,
});

const fetchTransactions = () =>
  load(signal =>
    transactionsStore.get({ ...filterParams(), page: page.value }, { signal })
  );

const fetchSummary = async () => {
  try {
    await transactionsStore.fetchSummary({
      start_date: filters.startDate || undefined,
      end_date: filters.endDate || undefined,
      currency: selectedCurrency.value || undefined,
    });
    const loaded = transactionsStore.getSummary;
    if (!selectedCurrency.value && loaded.currency) {
      selectedCurrency.value = loaded.currency;
    }
  } catch (error) {
    useAlert(error.message || t('FINANCE.COMMON.GENERIC_ERROR'));
  }
};

const handleCurrencyChange = value => {
  selectedCurrency.value = value;
  fetchSummary();
};

const refresh = () => {
  fetchTransactions();
  fetchSummary();
};

const scheduleSearch = () => {
  clearTimeout(searchTimer);
  page.value = 1;
  searchTimer = setTimeout(refresh, SEARCH_DEBOUNCE_MS);
};

const handleFilterChange = () => {
  page.value = 1;
  refresh();
};

const handlePageChange = newPage => {
  page.value = newPage;
  fetchTransactions();
};

const handleCreate = () => formRef.value?.open();
const handleEdit = transaction => formRef.value?.open({ transaction });

// Money in on a deal: the deal itself stays as it is, but the person is shown
// the way to close it as won (nothing is changed for them).
const suggestClosingDeal = deal => {
  if (!deal?.id) return false;
  useAlert(t('FINANCE.TRANSACTIONS.PAID_DEAL_HINT', { name: deal.name }), {
    type: 'link',
    to: accountScopedRoute('crm_deal_detail_index', { dealId: deal.id }),
    message: t('FINANCE.TRANSACTIONS.OPEN_DEAL'),
    duration: 8000,
  });
  return true;
};

const handleSubmit = async ({ payload, id }) => {
  try {
    if (id) {
      await transactionsStore.update(id, { finance_transaction: payload });
      useAlert(t('FINANCE.TRANSACTIONS.UPDATE_SUCCESS'));
    } else {
      await transactionsStore.create({ finance_transaction: payload });
      useAlert(t('FINANCE.TRANSACTIONS.CREATE_SUCCESS'));
    }
    formRef.value?.close();
    refresh();
  } catch (error) {
    useAlert(error.message || t('FINANCE.TRANSACTIONS.SAVE_ERROR'));
  }
};

// The most common edit, settling a planned entry, in one click. A second click while the
// first is on its way is ignored.
const markingPaid = new Set();
const handleMarkPaid = async transaction => {
  if (markingPaid.has(transaction.id)) return;
  markingPaid.add(transaction.id);
  try {
    await transactionsStore.updateStatus(transaction.id, 'paid');
    if (transaction.kind !== 'income' || !suggestClosingDeal(transaction.deal))
      useAlert(t('FINANCE.TRANSACTIONS.MARK_PAID_SUCCESS'));
    refresh();
  } catch (error) {
    useAlert(error.message || t('FINANCE.TRANSACTIONS.SAVE_ERROR'));
  } finally {
    markingPaid.delete(transaction.id);
  }
};

const handleDelete = async transaction => {
  try {
    await transactionsStore.delete(transaction.id);
    useAlert(t('FINANCE.TRANSACTIONS.DELETE_SUCCESS'));
    refresh();
  } catch (error) {
    useAlert(error.message || t('FINANCE.TRANSACTIONS.DELETE_ERROR'));
  }
};

// Exports all entries that match the current filters, for a monthly closing.
const handleExport = async () => {
  try {
    const blob = await transactionsStore.exportCsv(filterParams());
    downloadBlobFile(
      `financeiro-${new Date().toISOString().slice(0, 10)}.csv`,
      blob
    );
    useAlert(t('FINANCE.TRANSACTIONS.EXPORT_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('FINANCE.TRANSACTIONS.EXPORT_ERROR'));
  }
};

watch(() => filters.search, scheduleSearch);
watch(() => [filters.startDate, filters.endDate], handleFilterChange);

onBeforeUnmount(() => clearTimeout(searchTimer));

onMounted(() => {
  if (!accountsStore.getAccounts.length) accountsStore.get();
  refresh();
  // Opened from an accepted proposal: the new entry starts filled in.
  const prefill = window.history.state?.financePrefill;
  if (prefill) {
    formRef.value?.open({ transaction: prefill });
    // Once: a reload or coming back must not open the form again.
    window.history.replaceState(
      { ...window.history.state, financePrefill: null },
      ''
    );
  }
});

const clearFilters = () => {
  Object.assign(filters, {
    search: '',
    kind: '',
    status: '',
    financeAccountId: '',
    startDate: '',
    endDate: '',
  });
  fetchTransactions();
  fetchSummary();
};
</script>

<template>
  <ModulePageLayout
    :title="t('FINANCE.OVERVIEW.TITLE')"
    :subtitle="t('FINANCE.OVERVIEW.SUBTITLE')"
  >
    <template #actions>
      <Select
        v-if="currencyOptions.length > 1"
        size="sm"
        :model-value="currency"
        :options="currencyOptions"
        :aria-label="t('FINANCE.OVERVIEW.CURRENCY')"
        @update:model-value="handleCurrencyChange"
      />
      <Button
        size="sm"
        color="slate"
        variant="outline"
        icon="i-lucide-download"
        :label="t('FINANCE.TRANSACTIONS.EXPORT')"
        :is-loading="isExporting"
        @click="handleExport"
      />
      <Button
        v-if="isAdmin"
        size="sm"
        color="blue"
        icon="i-lucide-plus"
        :label="t('FINANCE.TRANSACTIONS.NEW')"
        @click="handleCreate"
      />
    </template>

    <div class="flex flex-col min-h-0 md:h-full">
      <PixReceipts
        v-if="showPix"
        :key="accountId"
        :can-reconcile="isAdmin"
        @reconciled="refresh"
      />
      <dl
        class="grid mx-4 mt-4 border rounded-lg sm:mx-6 border-n-weak divide-y divide-n-weak lg:grid-cols-3 lg:divide-y-0 lg:divide-x lg:rtl:divide-x-reverse"
      >
        <div
          class="flex flex-wrap items-baseline justify-between min-w-0 gap-x-3 gap-y-1 px-3 py-2.5 lg:flex-col lg:items-stretch sm:px-4"
        >
          <dt class="text-xs font-medium text-n-slate-11">
            {{ t('FINANCE.OVERVIEW.INCOME') }}
          </dt>
          <dd
            data-finance-overview-total
            class="min-w-0 max-w-full m-0 text-base font-semibold tabular-nums [overflow-wrap:anywhere] xl:text-xl text-n-teal-11"
          >
            {{ formatFinanceCurrency(summary.income.total, currency) }}
          </dd>
          <dd
            class="w-full m-0 text-xs leading-5 text-n-slate-11 [overflow-wrap:anywhere]"
          >
            {{ incomeBreakdown }}
          </dd>
        </div>
        <div
          class="flex flex-wrap items-baseline justify-between min-w-0 gap-x-3 gap-y-1 px-3 py-2.5 lg:flex-col lg:items-stretch sm:px-4"
        >
          <dt class="text-xs font-medium text-n-slate-11">
            {{ t('FINANCE.OVERVIEW.EXPENSE') }}
          </dt>
          <dd
            data-finance-overview-total
            class="min-w-0 max-w-full m-0 text-base font-semibold tabular-nums [overflow-wrap:anywhere] xl:text-xl text-n-ruby-11"
          >
            {{ formatFinanceCurrency(summary.expense.total, currency) }}
          </dd>
          <dd
            class="w-full m-0 text-xs leading-5 text-n-slate-11 [overflow-wrap:anywhere]"
          >
            {{ expenseBreakdown }}
          </dd>
        </div>
        <div
          class="flex flex-wrap items-baseline justify-between min-w-0 gap-x-3 gap-y-1 px-3 py-2.5 lg:flex-col lg:items-stretch sm:px-4"
        >
          <dt class="text-xs font-medium text-n-slate-11">
            {{ t('FINANCE.OVERVIEW.BALANCE') }}
          </dt>
          <dd
            data-finance-overview-total
            class="min-w-0 max-w-full m-0 text-base font-semibold tabular-nums [overflow-wrap:anywhere] xl:text-xl"
            :class="realizedBalance < 0 ? 'text-n-ruby-11' : 'text-n-slate-12'"
          >
            {{ formatFinanceCurrency(realizedBalance, currency) }}
          </dd>
          <dd
            class="w-full m-0 text-xs leading-5 text-n-slate-11 [overflow-wrap:anywhere]"
          >
            {{ balanceBreakdown }}
          </dd>
        </div>
      </dl>

      <ModuleToolbar>
        <ModuleSearchField
          v-model="filters.search"
          :label="t('FINANCE.TRANSACTIONS.SEARCH_PLACEHOLDER')"
          :placeholder="t('FINANCE.TRANSACTIONS.SEARCH_PLACEHOLDER')"
          class="w-full sm:w-64"
        />
        <Select
          v-model="filters.kind"
          size="sm"
          :options="kindOptions"
          :aria-label="t('FINANCE.TRANSACTIONS.FORM.KIND')"
          @update:model-value="handleFilterChange"
        />
        <Select
          v-model="filters.status"
          size="sm"
          :options="statusOptions"
          :aria-label="t('FINANCE.TRANSACTIONS.FORM.STATUS')"
          @update:model-value="handleFilterChange"
        />
        <Select
          v-model="filters.financeAccountId"
          size="sm"
          :options="accountOptions"
          :aria-label="t('FINANCE.TRANSACTIONS.FORM.ACCOUNT')"
          @update:model-value="handleFilterChange"
        />
        <div class="flex flex-wrap items-center gap-2 text-sm text-n-slate-11">
          <label class="flex items-center gap-2">
            {{ t('FINANCE.TRANSACTIONS.FROM') }}
            <Input v-model="filters.startDate" type="date" size="sm" />
          </label>
          <label class="flex items-center gap-2">
            {{ t('FINANCE.TRANSACTIONS.TO') }}
            <Input v-model="filters.endDate" type="date" size="sm" />
          </label>
        </div>
      </ModuleToolbar>

      <div v-if="isLoading" class="flex items-center justify-center flex-1">
        <Spinner />
      </div>

      <ListLoadError
        v-else-if="loadError"
        :error="loadError"
        class="flex-1"
        @retry="fetchTransactions"
      />
      <EmptyStateLayout
        v-else-if="!transactions.length"
        :title="
          hasFilters
            ? t('GENERAL.EMPTY_FILTERED.TITLE')
            : t('FINANCE.TRANSACTIONS.EMPTY')
        "
        :subtitle="
          hasFilters
            ? t('GENERAL.EMPTY_FILTERED.SUBTITLE')
            : isAdmin
              ? t('FINANCE.TRANSACTIONS.EMPTY_SUBTITLE')
              : t('FINANCE.TRANSACTIONS.EMPTY_SUBTITLE_MEMBER')
        "
        :show-backdrop="false"
        :icon="hasFilters ? 'i-lucide-search-x' : 'i-lucide-wallet'"
        :steps="hasFilters ? [] : emptySteps"
      >
        <template #actions>
          <Button
            v-if="hasFilters"
            variant="faded"
            color="slate"
            icon="i-lucide-filter-x"
            :label="t('GENERAL.EMPTY_FILTERED.CLEAR')"
            @click="clearFilters"
          />
          <template v-else>
            <Button
              v-if="isAdmin"
              color="blue"
              :label="t('FINANCE.TRANSACTIONS.NEW')"
              @click="handleCreate"
            />
          </template>
        </template>
      </EmptyStateLayout>

      <RecordTable
        v-else
        :label="t('FINANCE.OVERVIEW.TITLE')"
        class="flex-1 min-h-0"
      >
        <thead>
          <tr>
            <th class="text-start">
              {{ t('FINANCE.TRANSACTIONS.COLUMNS.DESCRIPTION') }}
            </th>
            <th class="hidden text-start md:table-cell whitespace-nowrap">
              {{ t('FINANCE.TRANSACTIONS.COLUMNS.DUE_DATE') }}
            </th>
            <th class="hidden text-start lg:table-cell">
              {{ t('FINANCE.TRANSACTIONS.COLUMNS.ACCOUNT') }}
            </th>
            <th class="hidden text-start xl:table-cell">
              {{ t('FINANCE.TRANSACTIONS.COLUMNS.CATEGORY') }}
            </th>
            <th v-if="showTransactionColumns" class="text-start">
              {{ t('FINANCE.TRANSACTIONS.COLUMNS.KIND') }}
            </th>
            <th v-if="showTransactionColumns" class="text-start">
              {{ t('FINANCE.TRANSACTIONS.COLUMNS.STATUS') }}
            </th>
            <th class="text-end">
              {{ t('FINANCE.TRANSACTIONS.COLUMNS.AMOUNT') }}
            </th>
            <th v-if="isAdmin" class="text-end">
              {{ t('FINANCE.TRANSACTIONS.COLUMNS.ACTIONS') }}
            </th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="transaction in transactions" :key="transaction.id">
            <td class="min-w-32">
              <span class="block font-medium text-n-slate-12">
                {{ transaction.description || `#${transaction.id}` }}
              </span>
              <span
                v-if="transaction.dueDate"
                class="block text-xs tabular-nums text-n-slate-11 md:hidden"
              >
                {{ t('FINANCE.TRANSACTIONS.COLUMNS.DUE_DATE') }}
                {{ formatFinanceDate(transaction.dueDate) }}
              </span>
              <div
                v-if="!showTransactionColumns"
                class="flex flex-wrap gap-1 mt-1"
              >
                <FinanceKindBadge :kind="transaction.kind" />
                <FinanceStatusBadge :status="transaction.status" />
              </div>
            </td>
            <td class="hidden md:table-cell whitespace-nowrap tabular-nums">
              <span class="text-n-slate-11">
                {{ formatFinanceDate(transaction.dueDate) }}
              </span>
            </td>
            <td class="hidden lg:table-cell">
              <span class="text-n-slate-11">
                {{ transaction.financeAccount?.name || '—' }}
              </span>
            </td>
            <td class="hidden xl:table-cell">
              <span class="text-n-slate-11">
                {{ transaction.financeCategory?.name || '—' }}
              </span>
            </td>
            <td v-if="showTransactionColumns">
              <FinanceKindBadge :kind="transaction.kind" />
            </td>
            <td v-if="showTransactionColumns">
              <FinanceStatusBadge :status="transaction.status" />
            </td>
            <td
              class="text-end whitespace-nowrap tabular-nums"
              :class="
                transaction.kind === 'expense'
                  ? 'text-n-ruby-11'
                  : 'text-n-teal-11'
              "
            >
              {{
                formatFinanceCurrency(
                  transaction.amount,
                  transaction.financeAccount?.currency
                )
              }}
            </td>
            <td v-if="isAdmin">
              <RecordTableActions>
                <Button
                  v-if="transaction.status === 'planned'"
                  variant="ghost"
                  color="slate"
                  size="xs"
                  icon="i-lucide-check"
                  :aria-label="t('FINANCE.TRANSACTIONS.MARK_PAID')"
                  :title="t('FINANCE.TRANSACTIONS.MARK_PAID')"
                  @click="handleMarkPaid(transaction)"
                />
                <Button
                  variant="ghost"
                  color="slate"
                  size="xs"
                  icon="i-lucide-pencil"
                  :aria-label="t('FINANCE.COMMON.EDIT')"
                  @click="handleEdit(transaction)"
                />
                <!-- A paid entry is kept: the money already moved (see the history). -->
                <ConfirmButton
                  v-if="
                    transaction.deletable ?? transaction.status === 'planned'
                  "
                  variant="ghost"
                  color="slate"
                  confirm-color="ruby"
                  size="xs"
                  icon="i-lucide-trash-2"
                  :is-loading="isDeleting"
                  :aria-label="t('FINANCE.COMMON.DELETE')"
                  @click="handleDelete(transaction)"
                />
              </RecordTableActions>
            </td>
          </tr>
        </tbody>
      </RecordTable>

      <PaginationFooter
        v-if="!isLoading && !loadError && meta.count > TRANSACTIONS_PER_PAGE"
        :current-page="page"
        :total-items="meta.count"
        :items-per-page="TRANSACTIONS_PER_PAGE"
        @update:current-page="handlePageChange"
      />
    </div>

    <FinanceTransactionFormDialog
      ref="formRef"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
  </ModulePageLayout>
</template>
