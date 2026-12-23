<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useOpenNewFromQuery } from 'dashboard/composables/useOpenNewFromQuery';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useFinanceAccountsStore } from 'dashboard/stores/finance/accounts';
import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import {
  accountKindColor,
  accountKindLabelKey,
  formatFinanceCurrency,
} from 'dashboard/helper/finance/constants';
import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import FinanceAccountFormDialog from '../components/FinanceAccountFormDialog.vue';

const { t } = useI18n();
const { isAdmin } = useAdmin();

const accountsStore = useFinanceAccountsStore();

const formRef = ref(null);

const accounts = computed(() => accountsStore.getAccounts);
const uiFlags = computed(() => accountsStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !accounts.value.length
);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const fetchAccounts = async () => {
  try {
    await accountsStore.get();
  } catch (error) {
    useAlert(error.message || t('FINANCE.COMMON.GENERIC_ERROR'));
  }
};

const handleCreate = () => formRef.value?.open();
const handleEdit = financeAccount => formRef.value?.open({ financeAccount });

useOpenNewFromQuery(handleCreate);

const handleSubmit = async ({ payload, id }) => {
  try {
    if (id) {
      await accountsStore.update(id, { finance_account: payload });
      useAlert(t('FINANCE.ACCOUNTS.UPDATE_SUCCESS'));
    } else {
      await accountsStore.create({ finance_account: payload });
      useAlert(t('FINANCE.ACCOUNTS.CREATE_SUCCESS'));
    }
    formRef.value?.close();
    // Only the list carries the current balances.
    fetchAccounts();
  } catch (error) {
    useAlert(error.message || t('FINANCE.ACCOUNTS.SAVE_ERROR'));
  }
};

const handleDelete = async financeAccount => {
  try {
    await accountsStore.delete(financeAccount.id);
    useAlert(t('FINANCE.ACCOUNTS.DELETE_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('FINANCE.ACCOUNTS.DELETE_ERROR'));
  }
};

onMounted(fetchAccounts);
</script>

<template>
  <ModulePageLayout
    :title="t('FINANCE.ACCOUNTS.TITLE')"
    :subtitle="t('FINANCE.ACCOUNTS.SUBTITLE')"
  >
    <template #actions>
      <Button
        v-if="isAdmin"
        size="sm"
        color="blue"
        icon="i-lucide-plus"
        :label="t('FINANCE.ACCOUNTS.NEW')"
        @click="handleCreate"
      />
    </template>

    <div class="flex flex-col h-full min-h-0">
      <div v-if="isLoading" class="flex items-center justify-center flex-1">
        <Spinner />
      </div>

      <EmptyStateLayout
        v-else-if="!accounts.length"
        :title="t('FINANCE.ACCOUNTS.EMPTY')"
        :subtitle="t('FINANCE.ACCOUNTS.EMPTY_SUBTITLE')"
        :show-backdrop="false"
      >
        <template #actions>
          <Button
            v-if="isAdmin"
            color="blue"
            :label="t('FINANCE.ACCOUNTS.NEW')"
            @click="handleCreate"
          />
        </template>
      </EmptyStateLayout>

      <div v-else class="flex-1 min-h-0 overflow-auto">
        <table class="w-full text-sm border-separate border-spacing-0">
          <thead class="sticky top-0 z-[1] bg-n-surface-1">
            <tr class="text-start text-n-slate-11">
              <th class="px-4 py-3 font-medium text-start">
                {{ t('FINANCE.ACCOUNTS.COLUMNS.NAME') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('FINANCE.ACCOUNTS.COLUMNS.KIND') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
                {{ t('FINANCE.ACCOUNTS.COLUMNS.CURRENCY') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-end md:table-cell">
                {{ t('FINANCE.ACCOUNTS.COLUMNS.OPENING_BALANCE') }}
              </th>
              <th class="px-4 py-3 font-medium text-end">
                {{ t('FINANCE.ACCOUNTS.COLUMNS.CURRENT_BALANCE') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
                {{ t('FINANCE.ACCOUNTS.COLUMNS.STATUS') }}
              </th>
              <th class="w-24 px-4 py-3">
                {{ t('FINANCE.ACCOUNTS.COLUMNS.ACTIONS') }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr
              v-for="financeAccount in accounts"
              :key="financeAccount.id"
              class="group hover:bg-n-alpha-1"
            >
              <td class="px-4 py-3 border-t border-n-weak">
                <span class="font-medium text-n-slate-12">
                  {{ financeAccount.name }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <WootLabel
                  compact
                  :label="t(accountKindLabelKey(financeAccount.kind))"
                  :color="accountKindColor(financeAccount.kind)"
                />
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
                <span class="text-n-slate-11">
                  {{ financeAccount.currency || '—' }}
                </span>
              </td>
              <td
                class="hidden px-4 py-3 border-t border-n-weak text-end whitespace-nowrap tabular-nums text-n-slate-11 md:table-cell"
              >
                {{
                  formatFinanceCurrency(
                    financeAccount.openingBalance,
                    financeAccount.currency
                  )
                }}
              </td>
              <td
                class="px-4 py-3 font-medium border-t border-n-weak text-end whitespace-nowrap tabular-nums"
                :class="
                  financeAccount.currentBalance < 0
                    ? 'text-n-ruby-11'
                    : 'text-n-slate-12'
                "
              >
                {{
                  formatFinanceCurrency(
                    financeAccount.currentBalance ??
                      financeAccount.openingBalance,
                    financeAccount.currency
                  )
                }}
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
                <span class="text-n-slate-11">
                  {{
                    financeAccount.active
                      ? t('FINANCE.COMMON.ACTIVE')
                      : t('FINANCE.COMMON.INACTIVE')
                  }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <div
                  class="flex items-center justify-end gap-1 opacity-0 group-hover:opacity-100 focus-within:opacity-100"
                >
                  <Button
                    v-if="isAdmin"
                    variant="ghost"
                    color="slate"
                    size="xs"
                    icon="i-lucide-pencil"
                    :aria-label="t('FINANCE.COMMON.EDIT')"
                    @click="handleEdit(financeAccount)"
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
                    @click="handleDelete(financeAccount)"
                  />
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <FinanceAccountFormDialog
      ref="formRef"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
  </ModulePageLayout>
</template>
