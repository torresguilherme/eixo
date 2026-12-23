<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import QRCode from 'qrcode';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useDraftInDealConversation } from 'dashboard/composables/useDraftInDealConversation';
import { pixChargeShareParams } from 'dashboard/helper/sharing/linkMessages';
import { usePixChargesStore } from 'dashboard/stores/pix/charges';
import {
  PIX_STATUS_OPTIONS,
  formatPixCurrency,
  formatPixDateTime,
} from 'dashboard/helper/pix/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import PixStatusBadge from '../components/PixStatusBadge.vue';
import PixChargeFormDialog from '../components/PixChargeFormDialog.vue';

const route = useRoute();
const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const { isAdmin } = useAdmin();

const chargesStore = usePixChargesStore();

const formRef = ref(null);
const qrDataUrl = ref('');

const chargeId = computed(() => route.params.chargeId);
const charge = computed(() => chargesStore.getChargeById(chargeId.value));

const { draftInDealConversation } = useDraftInDealConversation();
const isDrafting = ref(false);
const chargeDealId = computed(
  () => charge.value?.dealId || charge.value?.deal?.id || null
);
const canDraftInConversation = computed(
  () =>
    Boolean(chargeDealId.value) &&
    Boolean(charge.value?.publicPath) &&
    charge.value?.status === 'pending'
);
const handleDraftInConversation = async () => {
  isDrafting.value = true;
  try {
    const message = t(
      'PIX.SHARE.MESSAGE',
      pixChargeShareParams(charge.value, window.location.origin)
    );
    const opened = await draftInDealConversation(
      chargeDealId.value,
      message,
      route.query.conversationId
    );
    if (!opened) useAlert(t('PIX.DETAIL.NO_CONVERSATION'));
  } catch {
    useAlert(t('PIX.COMMON.GENERIC_ERROR'));
  } finally {
    isDrafting.value = false;
  }
};
const uiFlags = computed(() => chargesStore.getUIFlags);
const receiver = computed(() => chargesStore.getReceiver);
const isLoading = computed(() => uiFlags.value.fetchingItem && !charge.value);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const isPaid = computed(() => charge.value?.status === 'paid');
// Its receipt is in the Finance: refunds and corrections happen there, and the server
// refuses to change the charge.
const isSettled = computed(
  () =>
    isPaid.value &&
    Boolean(
      charge.value.financeTransactionId ||
        charge.value.confirmationSource === 'provider'
    )
);
const canBePaid = computed(
  () => charge.value?.status === 'pending' && !charge.value.overdue
);
const confirmation = computed(() => {
  if (!isPaid.value) return '';
  const key = { provider: 'CONFIRMED_PROVIDER', manual: 'CONFIRMED_MANUAL' }[
    charge.value.confirmationSource
  ];
  return key ? t(`PIX.DETAIL.${key}`) : '';
});

const statusOptions = computed(() =>
  PIX_STATUS_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const publicUrl = computed(() => {
  const path = charge.value?.publicPath;
  return path ? `${window.location.origin}${path}` : '';
});

const webhookUrl = computed(() => {
  const path = charge.value?.webhookPath;
  return path ? `${window.location.origin}${path}` : '';
});

const goToList = () => router.push(accountScopedRoute('pix_index'));

const generateQrCode = async () => {
  if (!charge.value?.brCode) {
    qrDataUrl.value = '';
    return;
  }
  try {
    qrDataUrl.value = await QRCode.toDataURL(charge.value.brCode, {
      margin: 1,
      width: 220,
    });
  } catch {
    qrDataUrl.value = '';
  }
};

const loadCharge = async () => {
  try {
    await chargesStore.getById(chargeId.value);
  } catch {
    // Without the charge the page shows its own not-found state; a toast
    // only helps when a refresh fails over a charge already on screen.
    if (charge.value) useAlert(t('PIX.DETAIL.LOAD_ERROR'));
  }
};

// Marking a charge paid by hand posts income and can win the deal, so it asks
// first; the other statuses change at once, as before.
const paidDialogRef = ref(null);
const statusSelectKey = ref(0);
const isConfirmingPaid = ref(false);

const applyStatus = async status => {
  try {
    await chargesStore.updateStatus(charge.value.id, status);
    useAlert(t('PIX.DETAIL.STATUS_UPDATE_SUCCESS'));
    loadCharge();
  } catch (error) {
    useAlert(error.message || t('PIX.DETAIL.STATUS_UPDATE_ERROR'));
  }
};

const handleStatusChange = status => {
  if (!charge.value || status === charge.value.status) return;
  if (status === 'paid') {
    paidDialogRef.value?.open();
    return;
  }
  applyStatus(status);
};

const confirmPaid = async () => {
  isConfirmingPaid.value = true;
  await applyStatus('paid');
  isConfirmingPaid.value = false;
  paidDialogRef.value?.close();
};

// The native select already shows "Pago"; redraw it with the real status.
const cancelPaid = () => {
  statusSelectKey.value += 1;
};

const handleEdit = () => formRef.value?.open({ charge: charge.value });

const handleSubmit = async ({ payload, isEdit, id }) => {
  try {
    if (isEdit) {
      await chargesStore.update(id, { pix_charge: payload });
      useAlert(t('PIX.DETAIL.UPDATE_SUCCESS'));
    } else {
      await chargesStore.create({ pix_charge: payload });
      useAlert(t('PIX.DETAIL.CREATE_SUCCESS'));
    }
    formRef.value?.close();
    loadCharge();
  } catch (error) {
    useAlert(error.message || t('PIX.DETAIL.SAVE_ERROR'));
  }
};

const handleDelete = async () => {
  try {
    await chargesStore.delete(charge.value.id);
    useAlert(t('PIX.DETAIL.DELETE_SUCCESS'));
    goToList();
  } catch (error) {
    useAlert(error.message || t('PIX.DETAIL.DELETE_ERROR'));
  }
};

const copyCode = async () => {
  try {
    await navigator.clipboard.writeText(charge.value.brCode);
    useAlert(t('PIX.COMMON.COPIED'));
  } catch {
    useAlert(t('PIX.COMMON.GENERIC_ERROR'));
  }
};

const copyPublicLink = async () => {
  try {
    await navigator.clipboard.writeText(publicUrl.value);
    useAlert(t('PIX.COMMON.COPIED'));
  } catch {
    useAlert(t('PIX.COMMON.GENERIC_ERROR'));
  }
};

const copyWebhookUrl = async () => {
  try {
    await navigator.clipboard.writeText(webhookUrl.value);
    useAlert(t('PIX.COMMON.COPIED'));
  } catch {
    useAlert(t('PIX.COMMON.GENERIC_ERROR'));
  }
};

const openPublicLink = () => {
  if (publicUrl.value) window.open(publicUrl.value, '_blank');
};

onMounted(() => {
  loadCharge();
  chargesStore.fetchReceiver();
});

watch(chargeId, loadCharge);

watch(() => charge.value?.brCode, generateQrCode, { immediate: true });
</script>

<template>
  <ModulePageLayout :title="charge?.description || t('PIX.DETAIL.TITLE')">
    <template #actions>
      <template v-if="charge">
        <Select
          v-if="isAdmin && !isSettled"
          :key="statusSelectKey"
          size="sm"
          :model-value="charge.status"
          :options="statusOptions"
          :aria-label="t('PIX.DETAIL.CHANGE_STATUS')"
          @update:model-value="handleStatusChange"
        />
        <Button
          v-if="canDraftInConversation"
          variant="outline"
          color="slate"
          size="sm"
          icon="i-lucide-message-square-text"
          :label="t('PIX.DETAIL.SEND_IN_CONVERSATION')"
          :is-loading="isDrafting"
          @click="handleDraftInConversation"
        />
        <Button
          variant="outline"
          color="slate"
          size="sm"
          icon="i-lucide-pencil"
          :label="t('PIX.COMMON.EDIT')"
          @click="handleEdit"
        />
        <Button
          v-if="publicUrl"
          variant="outline"
          color="slate"
          size="sm"
          icon="i-lucide-copy"
          :aria-label="t('PIX.COMMON.COPY')"
          @click="copyPublicLink"
        />
        <Button
          v-if="publicUrl"
          variant="outline"
          color="slate"
          size="sm"
          icon="i-lucide-external-link"
          :aria-label="t('PIX.DETAIL.OPEN_LINK')"
          @click="openPublicLink"
        />
        <ConfirmButton
          v-if="isAdmin && !isPaid"
          variant="outline"
          color="slate"
          confirm-color="ruby"
          size="sm"
          icon="i-lucide-trash-2"
          :is-loading="isDeleting"
          :aria-label="t('PIX.COMMON.DELETE')"
          @click="handleDelete"
        />
      </template>
    </template>

    <div v-if="isLoading" class="flex items-center justify-center h-full">
      <Spinner />
    </div>

    <section
      v-else-if="!charge"
      class="flex flex-col items-center justify-center w-full h-full gap-4"
    >
      <p class="mb-0 text-n-slate-11">
        {{ t('PIX.DETAIL.LOAD_ERROR') }}
      </p>
      <Button
        variant="faded"
        color="slate"
        :label="t('PIX.COMMON.BACK')"
        @click="goToList"
      />
    </section>

    <div v-else class="w-full min-w-0 max-w-5xl px-4 py-4 mx-auto sm:px-6">
      <div class="flex flex-col gap-4">
        <div>
          <Button
            variant="link"
            color="slate"
            size="sm"
            icon="i-lucide-arrow-left"
            :label="t('PIX.COMMON.BACK')"
            @click="goToList"
          />
        </div>
        <div
          class="flex flex-wrap items-center gap-3 pb-3 border-b border-n-weak"
        >
          <span
            class="text-xl font-semibold tabular-nums [overflow-wrap:anywhere] text-n-slate-12"
          >
            {{ formatPixCurrency(charge.amount) }}
          </span>
          <PixStatusBadge :status="charge.status" />
          <span
            v-if="charge.overdue"
            class="text-sm font-medium text-n-ruby-11"
          >
            {{ t('PIX.DETAIL.OVERDUE') }}
          </span>
        </div>

        <p
          v-if="isPaid"
          class="flex flex-wrap items-baseline mb-0 text-sm gap-x-2 gap-y-1 text-n-slate-11"
        >
          <span v-if="confirmation">{{ confirmation }}</span>
          <RouterLink
            v-if="charge.financeTransactionId"
            :to="
              accountScopedRoute('finance_transaction_index', {
                transactionId: charge.financeTransactionId,
              })
            "
            class="rounded-sm text-n-brand hover:underline focus-visible:outline focus-visible:outline-2 focus-visible:outline-n-brand"
          >
            {{ t('PIX.DETAIL.SEE_RECEIPT') }}
          </RouterLink>
        </p>

        <div
          v-if="canBePaid"
          class="flex flex-col gap-4 py-3 sm:flex-row sm:items-start"
        >
          <div class="flex flex-col items-center gap-2">
            <img
              v-if="qrDataUrl"
              :src="qrDataUrl"
              :alt="t('PIX.DETAIL.QR_ALT')"
              class="w-44 h-auto rounded-lg border border-n-weak sm:w-52"
              width="220"
              height="220"
            />
            <span v-else class="text-sm text-n-slate-11">
              {{ t('PIX.DETAIL.QR_UNAVAILABLE') }}
            </span>
          </div>

          <div class="flex flex-col flex-1 gap-2 min-w-0">
            <label
              for="pix-payment-code"
              class="text-sm font-medium text-n-slate-12"
            >
              {{ t('PIX.DETAIL.CODE') }}
            </label>
            <textarea
              id="pix-payment-code"
              readonly
              rows="4"
              :value="charge.brCode"
              class="w-full p-3 text-xs font-mono break-all reset-base border rounded-lg border-n-weak bg-n-alpha-black2 text-n-slate-12 focus-visible:outline focus-visible:outline-2 focus-visible:outline-n-brand"
            />
            <div class="flex items-center gap-2">
              <Button
                variant="outline"
                color="slate"
                size="sm"
                icon="i-lucide-copy"
                :label="t('PIX.DETAIL.COPY_CODE')"
                @click="copyCode"
              />
            </div>
          </div>
        </div>

        <dl
          class="grid gap-x-6 gap-y-3 py-3 border-y border-n-weak sm:grid-cols-2 lg:grid-cols-3"
        >
          <div>
            <dt class="text-xs text-n-slate-11">
              {{ t('PIX.DETAIL.RECEIVER') }}
            </dt>
            <dd class="mt-1 mb-0 text-n-slate-12">
              {{ charge.receiverName }}
            </dd>
            <dd class="mt-0 mb-0 text-sm text-n-slate-11">
              {{ charge.receiverCity }}
            </dd>
            <dd
              class="mt-0 mb-0 text-sm [overflow-wrap:anywhere] text-n-slate-11"
            >
              {{ charge.pixKey }}
            </dd>
          </div>
          <div>
            <dt class="text-xs text-n-slate-11">
              {{ t('PIX.DETAIL.EXPIRES_AT') }}
            </dt>
            <dd class="mt-1 mb-0 text-n-slate-12">
              {{
                charge.expiresAt
                  ? formatPixDateTime(charge.expiresAt)
                  : t('PIX.COMMON.NONE')
              }}
            </dd>
            <dt class="mt-3 text-xs text-n-slate-11">
              {{ t('PIX.DETAIL.PAID_AT') }}
            </dt>
            <dd class="mt-1 mb-0 text-n-slate-12">
              {{
                charge.paidAt
                  ? formatPixDateTime(charge.paidAt)
                  : t('PIX.COMMON.NONE')
              }}
            </dd>
          </div>
          <div>
            <dt class="text-xs text-n-slate-11">
              {{ t('PIX.DETAIL.CONTACT') }}
            </dt>
            <dd class="mt-1 mb-0 text-n-slate-12">
              <RouterLink
                v-if="charge.contact?.id"
                :to="
                  accountScopedRoute('contacts_edit', {
                    contactId: charge.contact.id,
                  })
                "
                class="rounded-sm [overflow-wrap:anywhere] text-n-brand hover:underline focus-visible:outline focus-visible:outline-2 focus-visible:outline-n-brand"
              >
                {{ charge.contact.name }}
              </RouterLink>
              <template v-else>{{ t('PIX.COMMON.NONE') }}</template>
            </dd>
          </div>
          <div>
            <dt class="text-xs text-n-slate-11">
              {{ t('PIX.DETAIL.PROPOSAL') }}
            </dt>
            <dd class="mt-1 mb-0 text-n-slate-12">
              <RouterLink
                v-if="charge.proposal?.id"
                :to="
                  accountScopedRoute('proposal_detail_index', {
                    proposalId: charge.proposal.id,
                  })
                "
                class="rounded-sm [overflow-wrap:anywhere] text-n-brand hover:underline focus-visible:outline focus-visible:outline-2 focus-visible:outline-n-brand"
              >
                {{ charge.proposal.title }}
              </RouterLink>
              <template v-else>{{ t('PIX.COMMON.NONE') }}</template>
            </dd>
          </div>

          <div v-if="charge.deal?.id">
            <dt class="text-xs text-n-slate-11">{{ t('PIX.FORM.DEAL') }}</dt>
            <dd class="mt-1 mb-0 text-sm">
              <RouterLink
                :to="
                  accountScopedRoute('crm_deal_detail_index', {
                    dealId: charge.deal.id,
                  })
                "
                class="rounded-sm [overflow-wrap:anywhere] text-n-brand hover:underline focus-visible:outline focus-visible:outline-2 focus-visible:outline-n-brand"
              >
                {{ charge.deal.name }}
              </RouterLink>
            </dd>
          </div>
        </dl>

        <div
          v-if="isAdmin && webhookUrl"
          class="flex flex-col gap-2 pt-4 border-t border-n-weak"
        >
          <span class="text-sm font-medium text-n-slate-12">
            {{ t('PIX.DETAIL.WEBHOOK_TITLE') }}
          </span>
          <span class="text-sm text-n-slate-11">
            {{ t('PIX.DETAIL.WEBHOOK_DESCRIPTION') }}
          </span>
          <div class="flex flex-wrap items-center gap-2">
            <input
              readonly
              :aria-label="t('PIX.DETAIL.WEBHOOK_TITLE')"
              :value="webhookUrl"
              class="flex-1 min-w-0 p-2 text-xs reset-base border rounded-lg border-n-weak bg-n-alpha-black2 text-n-slate-12"
            />
            <Button
              variant="outline"
              color="slate"
              size="sm"
              icon="i-lucide-copy"
              :label="t('PIX.DETAIL.COPY_WEBHOOK')"
              @click="copyWebhookUrl"
            />
          </div>
        </div>
      </div>
    </div>

    <Dialog
      ref="paidDialogRef"
      type="edit"
      :title="t('PIX.DETAIL.CONFIRM_PAID.TITLE')"
      :description="
        t('PIX.DETAIL.CONFIRM_PAID.DESCRIPTION', {
          amount: formatPixCurrency(charge?.amount),
        })
      "
      :confirm-button-label="t('PIX.DETAIL.CONFIRM_PAID.CONFIRM')"
      :is-loading="isConfirmingPaid"
      @confirm="confirmPaid"
      @close="cancelPaid"
    />

    <PixChargeFormDialog
      ref="formRef"
      :is-submitting="isSubmitting"
      :receiver="receiver"
      @submit="handleSubmit"
    />
  </ModulePageLayout>
</template>
