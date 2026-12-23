<script setup>
import { computed, nextTick, onMounted, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useFinanceAccess } from 'dashboard/composables/useFinanceAccess';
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
  newIdempotencyKey,
  situationLabelKey,
  todayIsoDate,
} from 'dashboard/helper/finance/constants';
import FinanceChoice from './FinanceChoice.vue';

const props = defineProps({
  transaction: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const REASON_MAX_LENGTH = 255;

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
  paidOn: '',
  financeAccountId: '',
  financeCategoryId: '',
  contactId: '',
  dealId: '',
  changeReason: '',
});

const contactOptions = ref([]);
const dealOptions = ref([]);
const contactLabel = ref('');
const dealLabel = ref('');
const isLoadingContacts = ref(false);
const isLoadingDeals = ref(false);
const showDetails = ref(false);
// One key per opened form: sending it again after a lost answer never creates a second entry.
const idempotencyKey = ref('');

const isEditing = computed(() => Boolean(props.transaction?.id));
const wasPaid = computed(
  () => isEditing.value && props.transaction.status === 'paid'
);
// The bank decided the payment of a Pix receipt; only how it is organized can change.
const isPixReceipt = computed(() => Boolean(props.transaction?.pixChargeId));
const isPaid = computed(() => form.status === 'paid');

const kindOptions = computed(() => [
  { value: 'income', label: t('FINANCE.KINDS.INCOME') },
  { value: 'expense', label: t('FINANCE.KINDS.EXPENSE') },
]);

// Whoever cannot confirm payments records entries as planned.
const { canConfirmFinance } = useFinanceAccess();
const statusOptions = computed(() => {
  const side = form.kind.toUpperCase();
  return [
    {
      value: 'planned',
      label: t(situationLabelKey({ kind: form.kind, status: 'planned' })),
      hint: t(`FINANCE.TRANSACTIONS.FORM.STATUS_HINT.PLANNED_${side}`),
    },
    {
      value: 'paid',
      label: t(situationLabelKey({ kind: form.kind, status: 'paid' })),
      hint: t(`FINANCE.TRANSACTIONS.FORM.STATUS_HINT.PAID_${side}`),
    },
  ].filter(
    ({ value }) =>
      value !== 'paid' || canConfirmFinance.value || form.status === 'paid'
  );
});

// An account that was switched off only stays available to the entry already in it.
const accountOptions = computed(() =>
  accountsStore.getAccounts
    .filter(
      account =>
        account.active !== false ||
        account.id === props.transaction?.financeAccountId
    )
    .map(account => ({ value: account.id, label: account.name }))
);
const singleAccount = computed(() =>
  accountOptions.value.length === 1 &&
  accountOptions.value[0].value === form.financeAccountId
    ? accountOptions.value[0]
    : null
);

// Only categories of the entry kind (or "both") can be selected, so income and
// expense reporting is not mixed.
const categoryOptions = computed(() => [
  { value: '', label: t('FINANCE.TRANSACTIONS.FORM.NO_CATEGORY') },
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

const paidOnError = computed(() => {
  if (!isPaid.value || isPixReceipt.value) return '';
  if (!form.paidOn) return t('FINANCE.TRANSACTIONS.FORM.REQUIRED_PAID_ON');
  return form.paidOn > todayIsoDate()
    ? t('FINANCE.TRANSACTIONS.FORM.FUTURE_PAID_ON')
    : '';
});

// Changing what was already received or paid is a correction, so it asks why. The server
// applies the same rule.
const needsReason = computed(() => {
  if (!wasPaid.value) return false;
  const before = props.transaction;
  const replaced = (now, then) => Boolean(then) && now !== then;
  if (form.financeAccountId !== before.financeAccountId) return true;
  if (isPixReceipt.value) return false;
  return (
    form.status !== before.status ||
    form.kind !== before.kind ||
    Number(form.amount) !== Number(before.amount) ||
    form.paidOn !== (before.paidOn || '') ||
    replaced(form.contactId, before.contactId) ||
    replaced(form.dealId, before.dealId)
  );
});
const reasonError = computed(() =>
  needsReason.value && !form.changeReason.trim()
    ? t('FINANCE.TRANSACTIONS.FORM.REQUIRED_REASON')
    : ''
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
  contactLabel.value = option?.label || '';
};

const handleDealChange = value => {
  form.dealId = value;
  const option = dealOptions.value.find(item => item.value === value);
  dealLabel.value = option?.label || '';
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
  form.paidOn = toDateInput(transaction.paidOn);
  form.financeAccountId = transaction.financeAccountId ?? '';
  form.financeCategoryId = transaction.financeCategoryId ?? '';
  form.contactId = transaction.contactId ?? '';
  form.dealId = transaction.dealId ?? '';
  form.changeReason = '';

  contactLabel.value = transaction.contact?.name || '';
  dealLabel.value = transaction.deal?.name || '';
  showDetails.value = Boolean(form.contactId || form.dealId || form.notes);
  idempotencyKey.value = newIdempotencyKey();
};

watch(() => props.transaction, resetForm, { immediate: true });

// With a single account there is nothing to choose: a new entry starts on it.
watch(
  accountOptions,
  options => {
    if (isEditing.value || form.financeAccountId) return;
    if (options.length === 1) form.financeAccountId = options[0].value;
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

// "Already received" is most often about today.
watch(isPaid, paid => {
  if (paid && !form.paidOn) form.paidOn = todayIsoDate();
});

onMounted(() => {
  if (!accountsStore.getAccounts.length) accountsStore.get();
  if (!categoriesStore.getCategories.length) categoriesStore.get();
});

const organizationFields = () => ({
  description: form.description.trim() || null,
  notes: form.notes || null,
  due_date: form.dueDate || null,
  finance_account_id: form.financeAccountId,
  finance_category_id: form.financeCategoryId || null,
});

const paymentFields = () => ({
  kind: form.kind,
  status: form.status,
  // The decimal string as typed ("1500.50"); no float on the way to the API.
  amount: toMoneyParam(form.amount),
  ...(isPaid.value ? { paid_on: form.paidOn } : {}),
  contact_id: form.contactId || null,
  deal_id: form.dealId || null,
});

const buildPayload = () => ({
  ...organizationFields(),
  ...(isPixReceipt.value ? {} : paymentFields()),
  ...(isEditing.value
    ? { lock_version: props.transaction.lockVersion }
    : { idempotency_key: idempotencyKey.value }),
  ...(needsReason.value ? { change_reason: form.changeReason.trim() } : {}),
});

const formRef = ref(null);
// The reason sits at the end of the form, often below the fold.
const focusReason = async () => {
  await nextTick();
  formRef.value
    ?.querySelector('input[data-test="finance-change-reason"]')
    ?.focus();
};

const handleSubmit = () => {
  // Enter or a second click while saving would create the entry twice.
  if (props.isSubmitting) return;
  attempt();
  if (accountError.value || amountError.value || paidOnError.value) return;
  if (reasonError.value) {
    focusReason();
    return;
  }
  emit('submit', { payload: buildPayload(), id: props.transaction?.id });
};
</script>

<template>
  <form
    ref="formRef"
    class="flex flex-col gap-5"
    @submit.prevent="handleSubmit"
  >
    <p
      v-if="isPixReceipt"
      class="flex gap-2 p-3 mb-0 text-sm rounded-lg bg-n-alpha-1 text-n-slate-12"
    >
      <span
        class="mt-0.5 i-lucide-lock size-4 shrink-0 text-n-slate-11"
        aria-hidden="true"
      />
      {{ t('FINANCE.TRANSACTIONS.FORM.PIX_LOCKED') }}
    </p>

    <FinanceChoice
      v-model="form.kind"
      :legend="t('FINANCE.TRANSACTIONS.FORM.KIND')"
      :options="kindOptions"
      :disabled="isPixReceipt"
    />

    <Input
      v-model="form.description"
      :label="t('FINANCE.TRANSACTIONS.FORM.DESCRIPTION')"
      :placeholder="
        t(
          `FINANCE.TRANSACTIONS.FORM.DESCRIPTION_PLACEHOLDER_${form.kind.toUpperCase()}`
        )
      "
      maxlength="255"
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <MoneyInput
        v-model="form.amount"
        :currency="amountCurrency"
        :label="t('FINANCE.TRANSACTIONS.FORM.AMOUNT')"
        :disabled="isPixReceipt"
        :message="reveal('amount', amountError)"
        :message-type="reveal('amount', amountError) ? 'error' : 'info'"
        @blur="touch('amount')"
      />
      <label class="flex flex-col gap-1">
        <span class="mb-0.5 text-heading-3 text-n-slate-12">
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

    <FinanceChoice
      v-model="form.status"
      :legend="t('FINANCE.TRANSACTIONS.FORM.STATUS')"
      :options="statusOptions"
      :disabled="isPixReceipt"
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input
        v-model="form.dueDate"
        type="date"
        :label="t('FINANCE.TRANSACTIONS.FORM.DUE_DATE')"
      />
      <Input
        v-if="isPaid"
        v-model="form.paidOn"
        type="date"
        :max="todayIsoDate()"
        :label="
          t(`FINANCE.TRANSACTIONS.FORM.PAID_ON_${form.kind.toUpperCase()}`)
        "
        :disabled="isPixReceipt"
        :message="reveal('paidOn', paidOnError)"
        :message-type="reveal('paidOn', paidOnError) ? 'error' : 'info'"
        @blur="touch('paidOn')"
      />
    </div>

    <p v-if="singleAccount" class="mb-0 text-sm text-n-slate-11">
      {{
        t(
          `FINANCE.TRANSACTIONS.FORM.SINGLE_ACCOUNT_${form.kind.toUpperCase()}`,
          {
            account: singleAccount.label,
          }
        )
      }}
    </p>
    <label v-else class="flex flex-col gap-1">
      <span class="mb-0.5 text-heading-3 text-n-slate-12">
        {{ t('FINANCE.TRANSACTIONS.FORM.ACCOUNT') }}
      </span>
      <Select
        v-model="form.financeAccountId"
        :options="accountOptions"
        :placeholder="t('FINANCE.TRANSACTIONS.FORM.CHOOSE_ACCOUNT')"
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

    <section class="pt-4 border-t border-n-weak">
      <button
        type="button"
        class="flex items-center justify-between w-full min-h-9 gap-3 p-0 text-sm font-medium border-0 rounded-md text-start text-n-slate-12 focus-visible:outline-2 focus-visible:outline-n-brand"
        :aria-expanded="showDetails"
        aria-controls="finance-form-details"
        @click="showDetails = !showDetails"
      >
        <span>
          {{ t('FINANCE.TRANSACTIONS.FORM.MORE_DETAILS') }}
          <span class="font-normal text-n-slate-11">
            {{
              t(
                `FINANCE.TRANSACTIONS.FORM.MORE_DETAILS_HINT_${form.kind.toUpperCase()}`
              )
            }}
          </span>
        </span>
        <span
          class="i-lucide-chevron-down size-4 shrink-0 text-n-slate-11 transition-transform duration-150 motion-reduce:transition-none"
          :class="{ 'rotate-180': showDetails }"
          aria-hidden="true"
        />
      </button>
      <div
        v-show="showDetails"
        id="finance-form-details"
        class="flex flex-col gap-4 mt-4"
      >
        <div v-if="!isPixReceipt" class="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <div class="flex flex-col min-w-0 gap-1">
            <span class="mb-0.5 text-heading-3 text-n-slate-12">
              {{
                t(
                  `FINANCE.TRANSACTIONS.FORM.CONTACT_${form.kind.toUpperCase()}`
                )
              }}
            </span>
            <ComboBox
              :model-value="form.contactId"
              :options="contactOptions"
              :display-label="contactLabel"
              :placeholder="t('FINANCE.TRANSACTIONS.FORM.SEARCH_CONTACT')"
              :loading="isLoadingContacts"
              use-api-results
              @open="searchContacts('')"
              @search="searchContacts"
              @update:model-value="handleContactChange"
            />
          </div>
          <div class="flex flex-col min-w-0 gap-1">
            <span class="mb-0.5 text-heading-3 text-n-slate-12">
              {{ t('FINANCE.TRANSACTIONS.FORM.DEAL') }}
            </span>
            <ComboBox
              :model-value="form.dealId"
              :options="dealOptions"
              :display-label="dealLabel"
              :placeholder="t('FINANCE.TRANSACTIONS.FORM.SEARCH_DEAL')"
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
          :placeholder="t('FINANCE.TRANSACTIONS.FORM.NOTES_PLACEHOLDER')"
          :max-length="5000"
          auto-height
          resize
        />
      </div>
    </section>

    <div
      v-if="needsReason"
      class="scroll-mb-24 p-4 border rounded-lg border-n-amber-6 bg-n-amber-2"
    >
      <Input
        v-model="form.changeReason"
        :label="t('FINANCE.TRANSACTIONS.FORM.REASON')"
        :placeholder="t('FINANCE.TRANSACTIONS.FORM.REASON_PLACEHOLDER')"
        :maxlength="REASON_MAX_LENGTH"
        :message="
          reveal('reason', reasonError) ||
          t('FINANCE.TRANSACTIONS.FORM.REASON_HINT')
        "
        :message-type="reveal('reason', reasonError) ? 'error' : 'info'"
        data-test="finance-change-reason"
        @blur="touch('reason')"
      />
    </div>

    <div
      class="sticky z-10 flex items-center justify-end gap-2 px-6 py-4 -mx-6 border-t -bottom-5 -mb-5 border-n-weak bg-n-solid-1"
    >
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
        :label="
          isEditing
            ? t('FINANCE.TRANSACTIONS.FORM.SAVE_CHANGES')
            : t('FINANCE.TRANSACTIONS.FORM.SAVE_NEW')
        "
        :is-loading="isSubmitting"
      />
    </div>
  </form>
</template>
