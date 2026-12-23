<script setup>
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import { toMoneyParam } from 'dashboard/helper/money';
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import {
  FINANCE_ACCOUNT_KINDS,
  DEFAULT_FINANCE_CURRENCY,
} from 'dashboard/helper/finance/constants';

const props = defineProps({
  financeAccount: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();

const form = reactive({
  name: '',
  kind: 'bank',
  currency: DEFAULT_FINANCE_CURRENCY,
  openingBalance: '',
  active: true,
});

const nameError = computed(() =>
  form.name.trim() ? '' : t('FINANCE.ACCOUNTS.FORM.REQUIRED_NAME')
);

const kindOptions = computed(() =>
  FINANCE_ACCOUNT_KINDS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const resetForm = () => {
  const account = props.financeAccount || {};
  form.name = account.name || '';
  form.kind = account.kind || 'bank';
  form.currency = account.currency || DEFAULT_FINANCE_CURRENCY;
  form.openingBalance = account.openingBalance ?? '';
  form.active = account.active === undefined ? true : Boolean(account.active);
};

watch(() => props.financeAccount, resetForm, { immediate: true });

const handleSubmit = () => {
  if (nameError.value) return;
  emit('submit', {
    payload: {
      name: form.name,
      kind: form.kind,
      currency: form.currency || null,
      opening_balance: toMoneyParam(form.openingBalance),
      active: form.active,
    },
    id: props.financeAccount?.id,
  });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.name"
      :label="t('FINANCE.ACCOUNTS.FORM.NAME')"
      :message="nameError"
      :message-type="nameError ? 'error' : 'info'"
      autofocus
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('FINANCE.ACCOUNTS.FORM.KIND') }}
        </span>
        <Select
          v-model="form.kind"
          :options="kindOptions"
          :aria-label="t('FINANCE.ACCOUNTS.FORM.KIND')"
          class="w-full"
        />
      </label>
      <Input
        v-model="form.currency"
        :label="t('FINANCE.ACCOUNTS.FORM.CURRENCY')"
        maxlength="3"
      />
    </div>

    <MoneyInput
      v-model="form.openingBalance"
      :currency="form.currency || DEFAULT_FINANCE_CURRENCY"
      allow-negative
      :label="t('FINANCE.ACCOUNTS.FORM.OPENING_BALANCE')"
    />

    <label class="flex items-center gap-2 cursor-pointer">
      <Switch v-model="form.active" />
      <span class="text-sm text-n-slate-12">
        {{ t('FINANCE.ACCOUNTS.FORM.ACTIVE') }}
      </span>
    </label>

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
        :disabled="Boolean(nameError)"
      />
    </div>
  </form>
</template>
