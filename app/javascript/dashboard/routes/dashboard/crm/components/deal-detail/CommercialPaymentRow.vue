<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAccount } from 'dashboard/composables/useAccount';
import { useFinanceAccess } from 'dashboard/composables/useFinanceAccess';
import { useAlert } from 'dashboard/composables';
import PixReceiptsAPI from 'dashboard/api/finance/pixReceipts';
import {
  formatPixCurrency,
  formatPixDateTime,
} from 'dashboard/helper/pix/constants';
import Button from 'dashboard/components-next/button/Button.vue';
import PixStatusBadge from '../../../pix/components/PixStatusBadge.vue';

const props = defineProps({
  charge: { type: Object, required: true },
  showFinance: { type: Boolean, required: true },
});

const emit = defineEmits(['reconciled']);
const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const { canConfirmFinance } = useFinanceAccess();
const saving = ref(false);

const status = computed(() =>
  props.charge.status === 'pending' && props.charge.overdue
    ? 'expired'
    : props.charge.status
);
const paid = computed(() => status.value === 'paid');
const recorded = computed(
  () => props.showFinance && props.charge.financeTransactionId
);

const copyCharge = async () => {
  try {
    await navigator.clipboard.writeText(
      new URL(props.charge.publicPath, window.location.origin).href
    );
    useAlert(t('PIX.COMMON.COPIED'));
  } catch {
    useAlert(t('PIX.COMMON.GENERIC_ERROR'));
  }
};

const reconcile = async () => {
  saving.value = true;
  try {
    const { data } = await PixReceiptsAPI.reconcile(props.charge.id);
    emit('reconciled', data.payload.finance_transaction_id);
    useAlert(t('FINANCE.PIX_RECEIPTS.RECONCILED'));
  } catch (error) {
    useAlert(
      error.response?.data?.error ||
        error.response?.data?.message ||
        t('FINANCE.PIX_RECEIPTS.RECONCILE_ERROR')
    );
  } finally {
    saving.value = false;
  }
};
</script>

<template>
  <li class="flex flex-col gap-2 py-3">
    <div class="flex flex-wrap items-start justify-between gap-2">
      <router-link
        class="text-sm font-medium break-words text-n-blue-11 hover:underline"
        :to="accountScopedRoute('pix_detail_index', { chargeId: charge.id })"
      >
        {{ charge.description || t('PIX.DETAIL.TITLE') }}
      </router-link>
      <span class="text-sm font-medium tabular-nums text-n-slate-12">
        {{ formatPixCurrency(charge.amount) }}
      </span>
    </div>
    <p
      v-if="charge.proposal?.title"
      class="mb-0 text-xs break-words text-n-slate-11"
    >
      {{ charge.proposal.title }}
    </p>
    <div class="flex flex-wrap items-center gap-x-2 gap-y-1">
      <PixStatusBadge :status="status" />
      <span v-if="paid && charge.paidAt" class="text-xs text-n-slate-11">
        {{ formatPixDateTime(charge.paidAt) }}
      </span>
      <span
        v-if="paid && showFinance"
        class="text-xs text-n-slate-11"
        role="status"
      >
        {{
          recorded
            ? t('CRM.DEAL_DETAIL.COMMERCIAL.POSTED')
            : t('CRM.DEAL_DETAIL.COMMERCIAL.UNPOSTED')
        }}
      </span>
    </div>
    <div
      v-if="status === 'pending' || (paid && showFinance)"
      class="flex flex-wrap items-center gap-2"
    >
      <Button
        v-if="status === 'pending'"
        size="sm"
        variant="faded"
        icon="i-lucide-copy"
        :label="t('CRM.DEAL_DETAIL.COMMERCIAL.COPY_PIX')"
        @click="copyCharge"
      />
      <router-link
        v-else-if="recorded"
        :to="
          accountScopedRoute('finance_transaction_index', {
            transactionId: charge.financeTransactionId,
          })
        "
        class="inline-flex items-center min-h-8 gap-1 text-sm font-medium text-n-blue-11 hover:underline"
      >
        {{ t('FINANCE.TRANSACTION_DETAIL.OPEN') }}
        <span class="i-lucide-arrow-up-right size-3.5" />
      </router-link>
      <Button
        v-else-if="canConfirmFinance"
        size="sm"
        variant="faded"
        icon="i-lucide-receipt"
        :label="t('FINANCE.PIX_RECEIPTS.RECONCILE')"
        :is-loading="saving"
        @click="reconcile"
      />
    </div>
  </li>
</template>
