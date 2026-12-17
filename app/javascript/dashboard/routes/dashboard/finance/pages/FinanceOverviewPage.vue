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
import Icon from 'dashboard/components-next/icon/Icon.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';
import PaginationFooter from 'dashboard/components-next/pagination/PaginationFooter.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import FinanceStatusBadge from '../components/FinanceStatusBadge.vue';
import FinanceKindBadge from '../components/FinanceKindBadge.vue';
import FinanceTransactionFormDialog from '../components/FinanceTransactionFormDialog.vue';
import PixReceipts from '../components/PixReceipts.vue';

const SEARCH_DEBOUNCE_MS = 300;
const TRANSACTIONS_PER_PAGE = 25;

const { t } = useI18n();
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
const emptySteps = computed(() => [
  t('FINANCE.TRANSACTIONS.EMPTY_STEP_1'),
  t('FINANCE.TRANSACTIONS.EMPTY_STEP_2'),
  t('FINANCE.TRANSACTIONS.EMPTY_STEP_3'),
]);

const transactions = computed(() => transactionsStore.getTransactions);
const meta = computed(() => transactionsStore.getMeta);
const summary = computed(() => transactionsStore.getSummary);
const uiFlags = computed(() => transactionsStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !transactions.value.length
);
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

const balanceBreakdown = computed(() =>
  t('FINANCE.OVERVIEW.BALANCE_BREAKDOWN', {
    income: formatFinanceCurrency(summary.value.balance.income, currency.value),
    expense: formatFinanceCurrency(
      summary.value.balance.expense,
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

const fetchTransactions = async () => {
  try {
    await transactionsStore.get({ ...filterParams(), page: page.value });
  } catch (error) {
    useAlert(error.message || t('FINANCE.COMMON.GENERIC_ERROR'));
  }
};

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

// The most common edit, settling a planned entry, in one click.
const handleMarkPaid = async transaction => {
  try {
    await transactionsStore.updateStatus(transaction.id, 'paid');
    if (transaction.kind !== 'income' || !suggestClosingDeal(transaction.deal))
      useAlert(t('FINANCE.TRANSACTIONS.MARK_PAID_SUCCESS'));
    refresh();
  } catch (error) {
    useAlert(error.message || t('FINANCE.TRANSACTIONS.SAVE_ERROR'));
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

    <div class="flex flex-col h-full min-h-0">
      <PixReceipts
        v-if="showPix"
        :key="accountId"
        :can-reconcile="isAdmin"
        @reconciled="refresh"
      />
      <div
        class="grid grid-cols-3 mx-4 mt-4 overflow-hidden border rounded-lg sm:mx-6 border-n-weak divide-x divide-n-weak"
      >
        <div class="flex flex-col min-w-0 gap-0.5 px-3 py-3 sm:px-4">
          <span class="text-xs truncate text-n-slate-11">
            {{ t('FINANCE.OVERVIEW.INCOME') }}
          </span>
          <span
            class="text-base font-semibold truncate sm:text-xl tabular-nums text-n-teal-11"
          >
            {{ formatFinanceCurrency(summary.income.total, currency) }}
          </span>
          <span class="hidden text-xs truncate sm:block text-n-slate-11">{{
            incomeBreakdown
          }}</span>
        </div>

        <div class="flex flex-col min-w-0 gap-0.5 px-3 py-3 sm:px-4">
          <span class="text-xs truncate text-n-slate-11">
            {{ t('FINANCE.OVERVIEW.EXPENSE') }}
          </span>
          <span
            class="text-base font-semibold truncate sm:text-xl tabular-nums text-n-ruby-11"
          >
            {{ formatFinanceCurrency(summary.expense.total, currency) }}
          </span>
          <span class="hidden text-xs truncate sm:block text-n-slate-11">{{
            expenseBreakdown
          }}</span>
        </div>

        <div class="flex flex-col min-w-0 gap-0.5 px-3 py-3 sm:px-4">
          <span class="text-xs truncate text-n-slate-11">
            {{ t('FINANCE.OVERVIEW.BALANCE') }}
          </span>
          <span
            class="text-base font-semibold truncate sm:text-xl tabular-nums text-n-slate-12"
          >
            {{ formatFinanceCurrency(summary.balance.total, currency) }}
          </span>
          <span class="hidden text-xs truncate sm:block text-n-slate-11">{{
            balanceBreakdown
          }}</span>
        </div>
      </div>

      <div class="px-4 py-3 border-b sm:px-6 border-n-weak">
        <div class="flex flex-wrap items-center gap-2">
          <div class="min-w-[14rem]">
            <Input
              v-model="filters.search"
              type="search"
              size="sm"
              :placeholder="t('FINANCE.TRANSACTIONS.SEARCH_PLACEHOLDER')"
              :aria-label="t('FINANCE.TRANSACTIONS.SEARCH_PLACEHOLDER')"
              :custom-input-class="['!ps-8']"
            >
              <template #prefix>
                <Icon
                  icon="i-lucide-search"
                  class="absolute -translate-y-1/2 text-n-slate-11 size-4 top-1/2 start-2"
                />
              </template>
            </Input>
          </div>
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
          <div class="flex items-center gap-2 text-sm text-n-slate-11">
            <label class="flex items-center gap-2">
              {{ t('FINANCE.TRANSACTIONS.FROM') }}
              <Input v-model="filters.startDate" type="date" size="sm" />
            </label>
            <label class="flex items-center gap-2">
              {{ t('FINANCE.TRANSACTIONS.TO') }}
              <Input v-model="filters.endDate" type="date" size="sm" />
            </label>
          </div>
        </div>
      </div>

      <div v-if="isLoading" class="flex items-center justify-center flex-1">
        <Spinner />
      </div>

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
            : t('FINANCE.TRANSACTIONS.EMPTY_SUBTITLE')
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

      <div v-else class="flex-1 min-h-0 overflow-auto">
        <table class="w-full text-sm border-separate border-spacing-0">
          <thead class="sticky top-0 z-[1] bg-n-surface-1">
            <tr class="text-start text-n-slate-11">
              <th class="px-4 py-3 font-medium text-start">
                {{ t('FINANCE.TRANSACTIONS.COLUMNS.DESCRIPTION') }}
              </th>
              <th
                class="hidden px-4 py-3 font-medium text-start md:table-cell whitespace-nowrap"
              >
                {{ t('FINANCE.TRANSACTIONS.COLUMNS.DUE_DATE') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
                {{ t('FINANCE.TRANSACTIONS.COLUMNS.ACCOUNT') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
                {{ t('FINANCE.TRANSACTIONS.COLUMNS.CATEGORY') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('FINANCE.TRANSACTIONS.COLUMNS.KIND') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('FINANCE.TRANSACTIONS.COLUMNS.STATUS') }}
              </th>
              <th class="px-4 py-3 font-medium text-end">
                {{ t('FINANCE.TRANSACTIONS.COLUMNS.AMOUNT') }}
              </th>
              <th class="w-24 px-4 py-3">
                {{ t('FINANCE.TRANSACTIONS.COLUMNS.ACTIONS') }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr
              v-for="transaction in transactions"
              :key="transaction.id"
              class="group hover:bg-n-alpha-1"
            >
              <td class="px-4 py-3 border-t border-n-weak">
                <span class="font-medium text-n-slate-12 line-clamp-1">
                  {{ transaction.description || `#${transaction.id}` }}
                </span>
              </td>
              <td
                class="hidden px-4 py-3 border-t border-n-weak md:table-cell whitespace-nowrap tabular-nums"
              >
                <span class="text-n-slate-11">
                  {{ formatFinanceDate(transaction.dueDate) }}
                </span>
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
                <span class="text-n-slate-11">
                  {{ transaction.financeAccount?.name || '—' }}
                </span>
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
                <span class="text-n-slate-11">
                  {{ transaction.financeCategory?.name || '—' }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <FinanceKindBadge :kind="transaction.kind" />
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <FinanceStatusBadge :status="transaction.status" />
              </td>
              <td
                class="px-4 py-3 border-t border-n-weak text-end whitespace-nowrap tabular-nums"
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
              <td class="px-4 py-3 border-t border-n-weak">
                <div
                  class="flex items-center justify-end gap-1 transition-opacity opacity-0 group-hover:opacity-100 focus-within:opacity-100 [@media(hover:none)]:opacity-100"
                >
                  <Button
                    v-if="isAdmin && transaction.status === 'planned'"
                    variant="ghost"
                    color="slate"
                    size="xs"
                    icon="i-lucide-check"
                    :aria-label="t('FINANCE.TRANSACTIONS.MARK_PAID')"
                    :title="t('FINANCE.TRANSACTIONS.MARK_PAID')"
                    @click="handleMarkPaid(transaction)"
                  />
                  <Button
                    v-if="isAdmin"
                    variant="ghost"
                    color="slate"
                    size="xs"
                    icon="i-lucide-pencil"
                    :aria-label="t('FINANCE.COMMON.EDIT')"
                    @click="handleEdit(transaction)"
                  />
                  <ConfirmButton
                    v-if="isAdmin"
                    variant="ghost"
                    color="slate"
                    confirm-color="ruby"
                    size="xs"
                    icon="i-lucide-trash-2"
                    :is-loading="isDeleting"
                    :aria-label="t('FINANCE.COMMON.DELETE')"
                    @click="handleDelete(transaction)"
                  />
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <PaginationFooter
        v-if="meta.count > TRANSACTIONS_PER_PAGE"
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
