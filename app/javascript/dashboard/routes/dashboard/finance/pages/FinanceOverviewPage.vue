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
import { useFinanceAccess } from 'dashboard/composables/useFinanceAccess';
import { useAccount } from 'dashboard/composables/useAccount';
import { useMapGetter } from 'dashboard/composables/store';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { downloadBlobFile } from 'dashboard/helper/downloadHelper';
import { useFinanceAccountsStore } from 'dashboard/stores/finance/accounts';
import { useFinanceTransactionsStore } from 'dashboard/stores/finance/transactions';
import {
  DEFAULT_FINANCE_CURRENCY,
  FINANCE_PERIODS,
  FINANCE_VIEWS,
  formatFinanceCurrency,
  formatFinanceDate,
  isEditable,
  periodRange,
} from 'dashboard/helper/finance/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import TabBar from 'dashboard/components-next/tabbar/TabBar.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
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
import FinanceActionDialog from '../components/FinanceActionDialog.vue';
import FinanceTransactionFormDialog from '../components/FinanceTransactionFormDialog.vue';
import PixReceipts from '../components/PixReceipts.vue';

const SEARCH_DEBOUNCE_MS = 300;
const TRANSACTIONS_PER_PAGE = 25;

const { t } = useI18n();
const { isPending: isLoading, loadError, load } = useListLoad();
const showTransactionColumns =
  useBreakpoints(breakpointsTailwind).greaterOrEqual('md');
const {
  canManageFinance,
  canConfirmFinance,
  canCorrectFinance,
  canExportFinance,
} = useFinanceAccess();
const { accountId, accountScopedRoute } = useAccount();
const isFeatureEnabled = useMapGetter('accounts/isFeatureEnabledonAccount');
const showPix = computed(() =>
  isFeatureEnabled.value(accountId.value, FEATURE_FLAGS.PIX)
);

const accountsStore = useFinanceAccountsStore();
const transactionsStore = useFinanceTransactionsStore();

const formRef = ref(null);
const actionRef = ref(null);
let searchTimer = null;
const page = ref(1);
const selectedCurrency = ref('');

const view = ref(FINANCE_VIEWS[0].value);
const period = ref(FINANCE_PERIODS[0]);
const filters = reactive({
  search: '',
  financeAccountId: '',
  startDate: '',
  endDate: '',
});

const hasRowActions = computed(
  () =>
    canManageFinance.value || canConfirmFinance.value || canCorrectFinance.value
);
// Changing a confirmed entry is a correction; a planned one is a plain edit.
const canEdit = transaction =>
  isEditable(transaction) &&
  (transaction.status === 'paid'
    ? canCorrectFinance.value
    : canManageFinance.value);

// With a filter on, an empty list means "nothing matches", not "nothing yet".
const hasFilters = computed(
  () =>
    view.value !== FINANCE_VIEWS[0].value ||
    Object.values(filters).some(Boolean)
);
// Who cannot record entries is told where entries come from instead of being asked to create one.
const emptySteps = computed(() =>
  canManageFinance.value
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

const viewCounts = computed(() => {
  const { income, expense } = summary.value;
  return {
    receivable: income.plannedCount,
    payable: expense.plannedCount,
    overdue: income.overdueCount + expense.overdueCount,
  };
});
const viewTabs = computed(() =>
  FINANCE_VIEWS.map(({ value }) => ({
    value,
    label: t(`FINANCE.VIEWS.${value.toUpperCase()}`),
    count: viewCounts.value[value],
  }))
);
const activeViewIndex = computed(() =>
  FINANCE_VIEWS.findIndex(({ value }) => value === view.value)
);

const periodOptions = computed(() =>
  FINANCE_PERIODS.map(value => ({
    value,
    label: t(`FINANCE.PERIODS.${value.toUpperCase()}`),
  }))
);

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

const money = value => formatFinanceCurrency(value, currency.value);

// Cash first: what moved, what is still open on each side, and where that leads. A forecast
// never reads as cash.
const openTotal = (key, side) => ({
  key,
  label: t(`FINANCE.OVERVIEW.${key}`),
  value: money(side.planned),
  hint: t('FINANCE.OVERVIEW.OPEN_COUNT', side.plannedCount),
  alert: side.overdueCount
    ? t('FINANCE.OVERVIEW.OVERDUE_AMOUNT', { amount: money(side.overdue) })
    : '',
});
const totals = computed(() => {
  const { income, expense, balance } = summary.value;
  return [
    {
      key: 'BALANCE',
      label: t('FINANCE.OVERVIEW.BALANCE'),
      value: money(balance.realized),
      hint: t('FINANCE.OVERVIEW.BALANCE_HINT', {
        received: money(income.paid),
        paid: money(expense.paid),
      }),
      isNegative: balance.realized < 0,
    },
    openTotal('RECEIVABLE', income),
    openTotal('PAYABLE', expense),
    {
      key: 'PROJECTED',
      label: t('FINANCE.OVERVIEW.PROJECTED'),
      value: money(balance.projected),
      hint: t('FINANCE.OVERVIEW.PROJECTED_HINT'),
      isNegative: balance.projected < 0,
    },
  ];
});

const scopeParams = () => ({
  finance_account_id: filters.financeAccountId || undefined,
  start_date: filters.startDate || undefined,
  end_date: filters.endDate || undefined,
});
const filterParams = () => ({
  ...scopeParams(),
  ...FINANCE_VIEWS[activeViewIndex.value].filters,
  q: filters.search.trim() || undefined,
});

const fetchTransactions = () =>
  load(signal =>
    transactionsStore.get({ ...filterParams(), page: page.value }, { signal })
  );

const fetchSummary = async () => {
  try {
    await transactionsStore.fetchSummary({
      ...scopeParams(),
      // One account has one currency; the server finds it.
      currency: filters.financeAccountId
        ? undefined
        : selectedCurrency.value || undefined,
    });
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

const handleViewChange = tab => {
  view.value = tab.value;
  page.value = 1;
  fetchTransactions();
};

// A named period fills both dates; "choose dates" keeps the ones on screen to be edited.
const handlePeriodChange = value => {
  if (value === 'custom') return;
  Object.assign(filters, periodRange(value));
};

const handlePageChange = newPage => {
  page.value = newPage;
  fetchTransactions();
};

// The day the money moved, or the day it is due while open.
const entryDate = transaction => transaction.paidOn || transaction.dueDate;

// The sign says the direction without relying on the color.
const signedAmount = ({ kind, amount, financeAccount }) =>
  `${kind === 'expense' ? '− ' : ''}${formatFinanceCurrency(amount, financeAccount?.currency)}`;
const amountClass = ({ kind, status }) => {
  if (status === 'canceled') return 'text-n-slate-10 line-through';
  return kind === 'expense' ? 'text-n-ruby-11' : 'text-n-teal-11';
};
const settleLabel = ({ kind }) =>
  t(`FINANCE.ACTIONS.SETTLE.${kind.toUpperCase()}.TITLE`);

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
    // Someone changed it first: show the current values behind the form.
    if (error.cause?.response?.status === 409) refresh();
  }
};

const handleSettle = transaction =>
  actionRef.value?.open('settle', transaction);

const handleActionDone = ({ transaction }) => {
  if (transaction.kind !== 'income' || !suggestClosingDeal(transaction.deal))
    useAlert(
      t(`FINANCE.ACTIONS.SETTLE.${transaction.kind.toUpperCase()}.SUCCESS`)
    );
  refresh();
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

// The dates have their own watcher, which would load everything a second time.
const clearFilters = () => {
  const hadDates = Boolean(filters.startDate || filters.endDate);
  view.value = FINANCE_VIEWS[0].value;
  period.value = FINANCE_PERIODS[0];
  Object.assign(filters, {
    search: '',
    financeAccountId: '',
    startDate: '',
    endDate: '',
  });
  if (!hadDates) handleFilterChange();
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
        v-if="canExportFinance"
        size="sm"
        color="slate"
        variant="outline"
        icon="i-lucide-download"
        :label="t('FINANCE.TRANSACTIONS.EXPORT')"
        :is-loading="isExporting"
        @click="handleExport"
      />
      <Button
        v-if="canManageFinance"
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
        :can-reconcile="canConfirmFinance"
        @reconciled="refresh"
      />
      <div class="flex flex-wrap items-center gap-2 px-4 pt-4 sm:px-6">
        <Select
          v-model="period"
          size="sm"
          :options="periodOptions"
          :aria-label="t('FINANCE.OVERVIEW.PERIOD')"
          @update:model-value="handlePeriodChange"
        />
        <template v-if="period === 'custom'">
          <label class="flex items-center gap-2 text-sm text-n-slate-11">
            {{ t('FINANCE.TRANSACTIONS.FROM') }}
            <Input v-model="filters.startDate" type="date" size="sm" />
          </label>
          <label class="flex items-center gap-2 text-sm text-n-slate-11">
            {{ t('FINANCE.TRANSACTIONS.TO') }}
            <Input v-model="filters.endDate" type="date" size="sm" />
          </label>
        </template>
        <Select
          v-if="accountsStore.getAccounts.length > 1"
          v-model="filters.financeAccountId"
          size="sm"
          :options="accountOptions"
          :aria-label="t('FINANCE.TRANSACTIONS.FORM.ACCOUNT')"
          @update:model-value="handleFilterChange"
        />
        <p
          v-if="filters.startDate || filters.endDate"
          class="w-full mb-0 text-xs text-n-slate-11"
        >
          {{ t('FINANCE.OVERVIEW.PERIOD_HINT') }}
        </p>
      </div>

      <dl
        class="grid grid-cols-1 gap-px mx-4 my-4 shrink-0 overflow-hidden border rounded-lg sm:grid-cols-2 xl:grid-cols-[1.4fr_1fr_1fr_1fr] sm:mx-6 border-n-weak bg-n-weak"
      >
        <div
          v-for="total in totals"
          :key="total.key"
          class="flex flex-col min-w-0 gap-1 px-4 py-3 bg-n-surface-1"
        >
          <dt class="text-sm text-n-slate-11">{{ total.label }}</dt>
          <dd
            data-finance-overview-total
            class="m-0 font-semibold tabular-nums [overflow-wrap:anywhere]"
            :class="[
              total.key === 'BALANCE' ? 'text-2xl' : 'text-lg',
              total.isNegative ? 'text-n-ruby-11' : 'text-n-slate-12',
            ]"
          >
            {{ total.value }}
          </dd>
          <dd class="m-0 text-xs leading-5 text-n-slate-11">
            {{ total.hint }}
            <span
              v-if="total.alert"
              class="font-medium whitespace-nowrap text-n-ruby-11"
            >
              · {{ total.alert }}
            </span>
          </dd>
        </div>
      </dl>

      <ModuleToolbar>
        <div class="max-w-full overflow-x-auto no-scrollbar">
          <TabBar
            :tabs="viewTabs"
            :initial-active-tab="activeViewIndex"
            @tab-changed="handleViewChange"
          />
        </div>
        <ModuleSearchField
          v-model="filters.search"
          :label="t('FINANCE.TRANSACTIONS.SEARCH_PLACEHOLDER')"
          :placeholder="t('FINANCE.TRANSACTIONS.SEARCH_PLACEHOLDER')"
          class="w-full sm:w-64 sm:ms-auto"
        />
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
            : canManageFinance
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
              v-if="canManageFinance"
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
              {{ t('FINANCE.TRANSACTIONS.COLUMNS.STATUS') }}
            </th>
            <th class="text-end">
              {{ t('FINANCE.TRANSACTIONS.COLUMNS.AMOUNT') }}
            </th>
            <th v-if="hasRowActions" class="text-end">
              {{ t('FINANCE.TRANSACTIONS.COLUMNS.ACTIONS') }}
            </th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="transaction in transactions" :key="transaction.id">
            <td class="min-w-32">
              <router-link
                :to="
                  accountScopedRoute('finance_transaction_index', {
                    transactionId: transaction.id,
                  })
                "
                class="block font-medium break-words text-n-slate-12 hover:underline"
              >
                {{ transaction.description || `#${transaction.id}` }}
              </router-link>
              <span
                v-if="transaction.contact?.name"
                class="block text-xs text-n-slate-11"
              >
                {{ transaction.contact.name }}
              </span>
              <span
                class="block text-xs tabular-nums text-n-slate-11 md:hidden"
              >
                {{ formatFinanceDate(entryDate(transaction)) }}
              </span>
              <div
                v-if="!showTransactionColumns"
                class="flex flex-wrap gap-1 mt-1"
              >
                <FinanceStatusBadge
                  :status="transaction.status"
                  :kind="transaction.kind"
                  :overdue="transaction.overdue"
                />
                <WootLabel
                  v-if="transaction.reversalOfId"
                  compact
                  :label="t('FINANCE.TRANSACTIONS.REFUND_BADGE')"
                />
              </div>
            </td>
            <td class="hidden md:table-cell whitespace-nowrap tabular-nums">
              <span class="text-n-slate-11">
                {{ formatFinanceDate(entryDate(transaction)) }}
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
              <div class="flex flex-wrap gap-1">
                <FinanceStatusBadge
                  :status="transaction.status"
                  :kind="transaction.kind"
                  :overdue="transaction.overdue"
                />
                <WootLabel
                  v-if="transaction.reversalOfId"
                  compact
                  :label="t('FINANCE.TRANSACTIONS.REFUND_BADGE')"
                />
              </div>
            </td>
            <td
              class="text-end whitespace-nowrap tabular-nums"
              :class="amountClass(transaction)"
            >
              {{ signedAmount(transaction) }}
            </td>
            <td v-if="hasRowActions">
              <RecordTableActions>
                <Button
                  v-if="canConfirmFinance && transaction.status === 'planned'"
                  variant="ghost"
                  color="slate"
                  size="xs"
                  icon="i-lucide-check"
                  :aria-label="settleLabel(transaction)"
                  :title="settleLabel(transaction)"
                  @click="handleSettle(transaction)"
                />
                <Button
                  v-if="canEdit(transaction)"
                  variant="ghost"
                  color="slate"
                  size="xs"
                  icon="i-lucide-pencil"
                  :aria-label="t('FINANCE.COMMON.EDIT')"
                  @click="handleEdit(transaction)"
                />
                <!-- Whatever was ever confirmed is kept: it is cancelled or refunded on its page. -->
                <ConfirmButton
                  v-if="canManageFinance && transaction.deletable"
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
    <FinanceActionDialog ref="actionRef" @done="handleActionDone" />
  </ModulePageLayout>
</template>
