<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRevealErrors } from 'dashboard/composables/useRevealErrors';
import Button from 'dashboard/components-next/button/Button.vue';
import ComboBox from 'dashboard/components-next/combobox/ComboBox.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import { toMoneyParam } from 'dashboard/helper/money';
import Select from 'dashboard/components-next/select/Select.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import ContactAPI from 'dashboard/api/contacts';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import { useFinanceAccountsStore } from 'dashboard/stores/finance/accounts';
import { useFinanceCategoriesStore } from 'dashboard/stores/finance/categories';
import {
  FINANCE_CATEGORY_KIND_BOTH,
  FINANCE_STATUS_OPTIONS,
  FINANCE_TRANSACTION_KINDS,
} from 'dashboard/helper/finance/constants';

const props = defineProps({
  transaction: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();
const { touch, reveal, attempt } = useRevealErrors();

const accountsStore = useFinanceAccountsStore();
const categoriesStore = useFinanceCategoriesStore();

const form = reactive({
  kind: 'income',
  status: 'planned',
  amount: '',
  description: '',
  notes: '',
  dueDate: '',
  financeAccountId: '',
  financeCategoryId: '',
  contactId: '',
  dealId: '',
});

const contactOptions = ref([]);
const dealOptions = ref([]);
const contactLabel = ref('');
const dealLabel = ref('');
const isLoadingContacts = ref(false);
const isLoadingDeals = ref(false);

const kindOptions = computed(() =>
  FINANCE_TRANSACTION_KINDS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const statusOptions = computed(() =>
  FINANCE_STATUS_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const accountOptions = computed(() =>
  accountsStore.getAccounts.map(account => ({
    value: account.id,
    label: account.name,
  }))
);

// Only categories of the entry kind (or "both") can be selected, so income and
// expense reporting is not mixed.
const categoryOptions = computed(() => [
  { value: '', label: t('FINANCE.COMMON.NONE') },
  ...categoriesStore.getCategories
    .filter(
      category =>
        category.kind === form.kind ||
        category.kind === FINANCE_CATEGORY_KIND_BOTH
    )
    .map(category => ({ value: category.id, label: category.name })),
]);

// An empty amount used to be saved as R$ 0,00; a launch needs a real value.
const amountError = computed(() =>
  form.amount !== '' && Number(form.amount) > 0
    ? ''
    : t('FINANCE.TRANSACTIONS.FORM.INVALID_AMOUNT')
);

// The amount is typed in the currency of the chosen account.
const amountCurrency = computed(
  () =>
    accountsStore.getAccounts.find(
      account => account.id === form.financeAccountId
    )?.currency || 'BRL'
);

const accountError = computed(() =>
  form.financeAccountId ? '' : t('FINANCE.TRANSACTIONS.FORM.REQUIRED_ACCOUNT')
);

const toContactOption = contact => ({
  value: contact.id,
  label: contact.email ? `${contact.name} (${contact.email})` : contact.name,
});

const searchContacts = async (query = '') => {
  isLoadingContacts.value = true;
  try {
    const { data } = await ContactAPI.search(query, 1, 'name');
    contactOptions.value = (data.payload || []).map(toContactOption);
  } catch {
    contactOptions.value = [];
  } finally {
    isLoadingContacts.value = false;
  }
};

const searchDeals = async (query = '') => {
  isLoadingDeals.value = true;
  try {
    const { data } = await CrmDealsAPI.get({ q: query, page: 1 });
    dealOptions.value = (data.payload || []).map(deal => ({
      value: deal.id,
      label: deal.name,
    }));
  } catch {
    dealOptions.value = [];
  } finally {
    isLoadingDeals.value = false;
  }
};

const handleContactChange = value => {
  form.contactId = value;
  const option = contactOptions.value.find(item => item.value === value);
  contactLabel.value = option?.label || contactLabel.value;
};

const handleDealChange = value => {
  form.dealId = value;
  const option = dealOptions.value.find(item => item.value === value);
  dealLabel.value = option?.label || dealLabel.value;
};

const toDateInput = value => {
  if (!value) return '';
  return String(value).slice(0, 10);
};

const resetForm = () => {
  const transaction = props.transaction || {};
  form.kind = transaction.kind || 'income';
  form.status = transaction.status || 'planned';
  form.amount = transaction.amount ?? '';
  form.description = transaction.description || '';
  form.notes = transaction.notes || '';
  form.dueDate = toDateInput(transaction.dueDate);
  form.financeAccountId = transaction.financeAccountId ?? '';
  form.financeCategoryId = transaction.financeCategoryId ?? '';
  form.contactId = transaction.contactId ?? '';
  form.dealId = transaction.dealId ?? '';

  contactLabel.value = transaction.contact?.name || '';
  dealLabel.value = transaction.deal?.name || '';
};

watch(() => props.transaction, resetForm, { immediate: true });

// With a single account there is nothing to choose: a new entry starts on it.
watch(
  () => accountsStore.getAccounts,
  accounts => {
    if (props.transaction?.id || form.financeAccountId) return;
    if (accounts.length === 1) form.financeAccountId = accounts[0].id;
  },
  { immediate: true }
);

// Drop a category that no longer matches after the kind changes.
watch(
  () => form.kind,
  () => {
    if (
      !categoryOptions.value.some(
        option => option.value === form.financeCategoryId
      )
    ) {
      form.financeCategoryId = '';
    }
  }
);

onMounted(() => {
  if (!accountsStore.getAccounts.length) accountsStore.get();
  if (!categoriesStore.getCategories.length) categoriesStore.get();
});

const buildPayload = () => ({
  kind: form.kind,
  status: form.status,
  // The decimal string as typed ("1500.50"); no float on the way to the API.
  amount: toMoneyParam(form.amount),
  description: form.description || null,
  notes: form.notes || null,
  due_date: form.dueDate || null,
  finance_account_id: form.financeAccountId,
  finance_category_id: form.financeCategoryId || null,
  contact_id: form.contactId || null,
  deal_id: form.dealId || null,
});

const handleSubmit = () => {
  // Enter or a second click while saving would create the entry twice.
  if (props.isSubmitting) return;
  attempt();
  if (accountError.value || amountError.value) return;
  emit('submit', { payload: buildPayload(), id: props.transaction?.id });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('FINANCE.TRANSACTIONS.FORM.KIND') }}
        </span>
        <Select
          v-model="form.kind"
          :options="kindOptions"
          :aria-label="t('FINANCE.TRANSACTIONS.FORM.KIND')"
          class="w-full"
        />
      </label>
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('FINANCE.TRANSACTIONS.FORM.STATUS') }}
        </span>
        <Select
          v-model="form.status"
          :options="statusOptions"
          :aria-label="t('FINANCE.TRANSACTIONS.FORM.STATUS')"
          class="w-full"
        />
      </label>
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <MoneyInput
        v-model="form.amount"
        :currency="amountCurrency"
        :label="t('FINANCE.TRANSACTIONS.FORM.AMOUNT')"
        :message="reveal('amount', amountError)"
        :message-type="reveal('amount', amountError) ? 'error' : 'info'"
        @blur="touch('amount')"
      />
      <Input
        v-model="form.dueDate"
        type="date"
        :label="t('FINANCE.TRANSACTIONS.FORM.DUE_DATE')"
      />
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('FINANCE.TRANSACTIONS.FORM.ACCOUNT') }}
        </span>
        <Select
          v-model="form.financeAccountId"
          :options="accountOptions"
          :aria-label="t('FINANCE.TRANSACTIONS.FORM.ACCOUNT')"
          class="w-full"
        />
        <span
          v-if="reveal('account', accountError)"
          class="text-xs text-n-ruby-11"
        >
          {{ accountError }}
        </span>
      </label>
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('FINANCE.TRANSACTIONS.FORM.CATEGORY') }}
        </span>
        <Select
          v-model="form.financeCategoryId"
          :options="categoryOptions"
          :aria-label="t('FINANCE.TRANSACTIONS.FORM.CATEGORY')"
          class="w-full"
        />
      </label>
    </div>

    <TextArea
      v-model="form.description"
      :label="t('FINANCE.TRANSACTIONS.FORM.DESCRIPTION')"
      :max-length="255"
      show-character-count
      auto-height
      resize
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <div class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('FINANCE.TRANSACTIONS.FORM.CONTACT') }}
        </span>
        <ComboBox
          :model-value="form.contactId"
          :options="contactOptions"
          :display-label="contactLabel || String(form.contactId || '')"
          :placeholder="t('FINANCE.TRANSACTIONS.FORM.CONTACT')"
          :loading="isLoadingContacts"
          use-api-results
          @open="searchContacts('')"
          @search="searchContacts"
          @update:model-value="handleContactChange"
        />
      </div>
      <div class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('FINANCE.TRANSACTIONS.FORM.DEAL') }}
        </span>
        <ComboBox
          :model-value="form.dealId"
          :options="dealOptions"
          :display-label="dealLabel || String(form.dealId || '')"
          :placeholder="t('FINANCE.TRANSACTIONS.FORM.DEAL')"
          :loading="isLoadingDeals"
          use-api-results
          @open="searchDeals('')"
          @search="searchDeals"
          @update:model-value="handleDealChange"
        />
      </div>
    </div>

    <TextArea
      v-model="form.notes"
      :label="t('FINANCE.TRANSACTIONS.FORM.NOTES')"
      :max-length="5000"
      show-character-count
      auto-height
      resize
    />

    <div class="flex items-center justify-end gap-2">
      <Button
        type="button"
        variant="outline"
        color="slate"
        :label="t('FINANCE.COMMON.CANCEL')"
        @click="emit('cancel')"
      />
      <Button
        type="submit"
        color="blue"
        :label="t('FINANCE.COMMON.SAVE')"
        :is-loading="isSubmitting"
      />
    </div>
  </form>
</template>
