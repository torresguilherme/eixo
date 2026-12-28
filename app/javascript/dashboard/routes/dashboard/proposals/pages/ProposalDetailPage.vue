<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import RecordTable from 'dashboard/components-next/table/RecordTable.vue';
import { useRoute, useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useFinanceAccess } from 'dashboard/composables/useFinanceAccess';
import { useMapGetter } from 'dashboard/composables/store';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import PixChargesAPI from 'dashboard/api/pix/charges';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useDraftInDealConversation } from 'dashboard/composables/useDraftInDealConversation';
import {
  proposalShareOrigin,
  proposalShareParams,
} from 'dashboard/helper/sharing/linkMessages';
import { receivablePrefill } from 'dashboard/helper/proposals/receivablePrefill';
import { useProposalsStore } from 'dashboard/stores/proposals/proposals';
import { usePixChargesStore } from 'dashboard/stores/pix/charges';
import {
  PROPOSAL_STATUS_OPTIONS,
  formatProposalCurrency,
  formatProposalDate,
  formatProposalDateTime,
  itemLineTotal,
} from 'dashboard/helper/proposals/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import StatusBadge from '../components/StatusBadge.vue';
import ProposalEmailDialog from '../components/ProposalEmailDialog.vue';
import PixChargeFormDialog from '../../pix/components/PixChargeFormDialog.vue';

const route = useRoute();
const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute, accountId } = useAccount();
const { isAdmin } = useAdmin();
const isFeatureEnabled = useMapGetter('accounts/isFeatureEnabledonAccount');
const showPix = computed(() =>
  isFeatureEnabled.value(accountId.value, FEATURE_FLAGS.PIX)
);
const { canManageFinance } = useFinanceAccess();
const showFinance = computed(
  () =>
    canManageFinance.value &&
    isFeatureEnabled.value(accountId.value, FEATURE_FLAGS.FINANCE)
);
const { draftInDealConversation } = useDraftInDealConversation();

const proposalsStore = useProposalsStore();
const pixChargesStore = usePixChargesStore();

const pixFormRef = ref(null);
const emailFormRef = ref(null);

const proposalId = computed(() => route.params.proposalId);
const proposal = computed(() =>
  proposalsStore.getProposalById(proposalId.value)
);
const uiFlags = computed(() => proposalsStore.getUIFlags);
const receiver = computed(() => pixChargesStore.getReceiver);
const isLoading = computed(() => uiFlags.value.fetchingItem && !proposal.value);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isEmailSubmitting = computed(() => uiFlags.value.sendingEmail);
const isPixSubmitting = ref(false);
const isCheckingPix = ref(false);

// A Pix is only meaningful once the client accepted the proposal.
const canGeneratePix = computed(
  () =>
    showPix.value &&
    proposal.value?.status === 'accepted' &&
    proposal.value?.paymentsVisible !== false
);

const isDraft = computed(() => proposal.value?.status === 'draft');
const isSent = computed(() => proposal.value?.status === 'sent');
const canChangeStatus = computed(
  () => isDraft.value || (isAdmin.value && isSent.value)
);

const items = computed(() => proposal.value?.proposalItems || []);

const statusOptions = computed(() =>
  PROPOSAL_STATUS_OPTIONS.filter(option => {
    if (option.value === 'draft') return isDraft.value;
    if (option.value === 'sent') return isSent.value || isDraft.value;
    return isAdmin.value;
  }).map(option => ({
    value: option.value,
    label: t(
      option.value === 'sent' && isDraft.value
        ? 'PROPOSALS.DETAIL.CONFIRM_EXTERNAL_SEND'
        : option.labelKey
    ),
  }))
);

const publicUrl = computed(() => {
  const path = proposal.value?.publicPath;
  return path ? `${proposalShareOrigin()}${path}` : '';
});

const discountAmount = computed(() => {
  const subtotal = Number(proposal.value?.subtotal) || 0;
  const total = Number(proposal.value?.total) || 0;
  return Math.max(subtotal - total, 0);
});

// Payments are a separate state from acceptance: a paid Pix only says how much
// arrived, never that the proposal or the deal is settled.
const paidAmount = computed(() => Number(proposal.value?.paidAmount) || 0);
const remainingAmount = computed(() => {
  const total = Number(proposal.value?.total) || 0;
  return Math.max(total - paidAmount.value, 0);
});

const lineTotal = item =>
  item.total === undefined || item.total === null
    ? itemLineTotal(item)
    : item.total;

const goToList = () => router.push(accountScopedRoute('proposals_index'));

const handleEdit = () =>
  router.push(
    accountScopedRoute('proposal_edit_index', { proposalId: proposalId.value })
  );

const loadProposal = async () => {
  try {
    await proposalsStore.getById(proposalId.value);
  } catch {
    // Without the proposal the page shows its own not-found state.
    if (proposal.value) useAlert(t('PROPOSALS.DETAIL.LOAD_ERROR'));
  }
};

const dealRoute = deal =>
  accountScopedRoute('crm_deal_detail_index', { dealId: deal.id });

const handleStatusChange = async status => {
  if (!proposal.value || status === proposal.value.status) return;
  try {
    await proposalsStore.updateStatus(proposal.value.id, status);
    // An accepted proposal moves its deal toward closing on the server: say
    // so, with the way to it, instead of leaving the card to be found.
    const deal = proposal.value?.deal;
    if (status === 'accepted' && deal?.id) {
      useAlert(t('PROPOSALS.DETAIL.ACCEPTED_DEAL_MOVED', { name: deal.name }), {
        type: 'link',
        to: dealRoute(deal),
        message: t('PROPOSALS.DETAIL.OPEN_DEAL'),
        duration: 8000,
      });
      return;
    }
    useAlert(t('PROPOSALS.DETAIL.STATUS_UPDATE_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.DETAIL.STATUS_UPDATE_ERROR'));
  }
};

const handleDelete = async () => {
  try {
    await proposalsStore.delete(proposal.value.id);
    useAlert(t('PROPOSALS.DETAIL.DELETE_SUCCESS'));
    goToList();
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.DETAIL.DELETE_ERROR'));
  }
};

const copyPublicLink = async () => {
  try {
    await navigator.clipboard.writeText(publicUrl.value);
    useAlert(t('PROPOSALS.COMMON.COPIED'));
  } catch {
    useAlert(t('PROPOSALS.COMMON.GENERIC_ERROR'));
  }
};

const openPublicLink = () => {
  if (publicUrl.value) window.open(publicUrl.value, '_blank');
};

// Only the fields the form reads are filled; the rest comes from the empty
// charge the dialog starts from.
const pixPrefill = computed(() => {
  const record = proposal.value;
  if (!record) return null;
  return {
    description: record.title,
    amount: record.total,
    pixKey: receiver.value.pixKey,
    receiverName: receiver.value.receiverName,
    receiverCity: receiver.value.receiverCity,
    proposalId: record.id,
  };
});

const openCharge = chargeId =>
  router.push(
    accountScopedRoute(
      'pix_detail_index',
      { chargeId },
      { conversationId: route.query.conversationId }
    )
  );

const openPixForm = async () => {
  const id = proposalId.value;
  isCheckingPix.value = true;
  try {
    const { data } = await PixChargesAPI.activeForProposal(id);
    if (id !== proposalId.value) return;
    if (data?.payload) {
      await openCharge(data.payload.id);
      return;
    }
    pixFormRef.value?.open({
      charge: {
        ...pixPrefill.value,
        amount: data?.meta?.remaining_amount ?? pixPrefill.value.amount,
      },
    });
  } catch {
    useAlert(t('PROPOSALS.DETAIL.GENERATE_PIX_ERROR'));
  } finally {
    isCheckingPix.value = false;
  }
};

const handlePixSubmit = async ({ payload }) => {
  isPixSubmitting.value = true;
  try {
    const { data } = await PixChargesAPI.createForProposal({
      pix_charge: payload,
    });
    pixFormRef.value?.close();
    await openCharge(data.payload.id);
  } catch (error) {
    useAlert(
      error.response?.data?.error ||
        error.response?.data?.message ||
        t('PROPOSALS.DETAIL.GENERATE_PIX_ERROR')
    );
  } finally {
    isPixSubmitting.value = false;
  }
};

// After a yes, what usually comes next: charge it, or plan the receivable.
const isAccepted = computed(() => proposal.value?.status === 'accepted');
const openPlannedReceivable = () =>
  router.push({
    ...accountScopedRoute('finance_overview_index'),
    state: { financePrefill: receivablePrefill(proposal.value) },
  });

const isDrafting = ref(false);
const canDraftInConversation = computed(
  () =>
    Boolean(proposal.value?.deal?.id) &&
    Boolean(publicUrl.value) &&
    proposal.value?.status !== 'canceled' &&
    !proposal.value?.validityElapsed
);
const handleDraftInConversation = async () => {
  isDrafting.value = true;
  try {
    const message = t(
      'PROPOSALS.SHARE.MESSAGE',
      proposalShareParams(proposal.value, proposalShareOrigin())
    );
    const opened = await draftInDealConversation(
      proposal.value.deal.id,
      message,
      route.query.conversationId
    );
    if (!opened) useAlert(t('PROPOSALS.DETAIL.NO_CONVERSATION'));
  } catch {
    useAlert(t('PROPOSALS.COMMON.GENERIC_ERROR'));
  } finally {
    isDrafting.value = false;
  }
};

const openEmailForm = () =>
  emailFormRef.value?.open({ proposal: proposal.value });

const handleEmailSubmit = async ({ email, subject, message }) => {
  try {
    await proposalsStore.sendEmail(proposal.value.id, {
      email,
      subject,
      message,
    });
    useAlert(t('PROPOSALS.DETAIL.EMAIL.SUCCESS'));
    emailFormRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.DETAIL.EMAIL.ERROR'));
  }
};

onMounted(loadProposal);
watch(proposalId, loadProposal);
watch(
  [showPix, accountId],
  ([enabled]) => {
    if (enabled)
      pixChargesStore.fetchReceiver().catch(() => {
        useAlert(t('PIX.COMMON.GENERIC_ERROR'));
      });
  },
  { immediate: true }
);
</script>

<template>
  <ModulePageLayout
    :title="proposal?.title || t('PROPOSALS.DETAIL.TITLE')"
    :subtitle="proposal?.number ? `#${proposal.number}` : ''"
  >
    <template #actions>
      <template v-if="proposal">
        <Select
          v-if="canChangeStatus"
          size="sm"
          :model-value="proposal.status"
          :options="statusOptions"
          :aria-label="t('PROPOSALS.DETAIL.CHANGE_STATUS')"
          @update:model-value="handleStatusChange"
        />
        <Button
          v-if="canDraftInConversation"
          variant="outline"
          color="slate"
          size="sm"
          icon="i-lucide-message-square-text"
          :label="t('PROPOSALS.DETAIL.SEND_IN_CONVERSATION')"
          :is-loading="isDrafting"
          @click="handleDraftInConversation"
        />
        <Button
          v-if="proposal.status !== 'canceled' && !proposal.validityElapsed"
          variant="outline"
          color="slate"
          size="sm"
          icon="i-lucide-mail"
          :label="t('PROPOSALS.DETAIL.SEND_EMAIL')"
          @click="openEmailForm"
        />
        <Button
          v-if="isDraft"
          variant="outline"
          color="slate"
          size="sm"
          icon="i-lucide-pencil"
          :label="t('PROPOSALS.COMMON.EDIT')"
          @click="handleEdit"
        />
        <ConfirmButton
          v-if="isAdmin"
          variant="outline"
          color="slate"
          confirm-color="ruby"
          size="sm"
          icon="i-lucide-trash-2"
          :is-loading="isDeleting"
          :aria-label="t('PROPOSALS.COMMON.DELETE')"
          @click="handleDelete"
        />
      </template>
    </template>

    <div v-if="isLoading" class="flex items-center justify-center h-full">
      <Spinner />
    </div>

    <section
      v-else-if="!proposal"
      class="flex flex-col items-center justify-center w-full h-full gap-4"
    >
      <p class="mb-0 text-n-slate-11">
        {{ t('PROPOSALS.DETAIL.LOAD_ERROR') }}
      </p>
      <Button
        variant="faded"
        color="slate"
        :label="t('PROPOSALS.COMMON.BACK')"
        @click="goToList"
      />
    </section>

    <div
      v-else
      class="flex flex-col w-full min-w-0 max-w-5xl gap-4 px-4 py-4 mx-auto sm:px-6"
    >
      <Button
        variant="link"
        color="slate"
        size="sm"
        icon="i-lucide-arrow-left"
        :label="t('PROPOSALS.COMMON.BACK')"
        @click="goToList"
      />
      <div class="flex flex-wrap items-center gap-3">
        <StatusBadge :status="proposal.status" />
        <span class="text-sm text-n-slate-11">
          {{ t('PROPOSALS.DETAIL.VALID_UNTIL') }}:
          {{ formatProposalDate(proposal.validUntil) }}
        </span>
      </div>

      <div
        v-if="isAccepted && (canGeneratePix || showFinance)"
        class="flex flex-wrap items-center gap-2 py-3 border-y border-n-weak"
      >
        <span class="text-sm text-n-slate-12 me-auto">
          {{ t('PROPOSALS.DETAIL.NEXT_STEPS') }}
        </span>
        <Button
          v-if="canGeneratePix"
          size="sm"
          variant="faded"
          color="slate"
          icon="i-lucide-qr-code"
          :label="t('CRM.DEAL_DETAIL.COMMERCIAL.OPEN_OR_GENERATE_PIX')"
          :is-loading="isCheckingPix"
          @click="openPixForm"
        />
        <Button
          v-if="showFinance"
          size="sm"
          variant="faded"
          color="slate"
          icon="i-lucide-calendar-clock"
          :label="t('PROPOSALS.DETAIL.PLAN_RECEIVABLE')"
          @click="openPlannedReceivable"
        />
      </div>

      <div
        v-if="proposal.validityElapsed"
        class="px-4 py-3 text-sm border rounded-lg border-n-amber-4 bg-n-amber-2 text-n-amber-11"
      >
        {{ t('PROPOSALS.DETAIL.VALIDITY_ELAPSED') }}
      </div>

      <dl class="grid gap-x-6 gap-y-3 py-3 sm:grid-cols-2 lg:grid-cols-3">
        <div class="flex flex-col gap-0.5">
          <dt class="text-xs text-n-slate-11">
            {{ t('PROPOSALS.DETAIL.CONTACT') }}
          </dt>
          <dd class="m-0 text-sm [overflow-wrap:anywhere] text-n-slate-12">
            <RouterLink
              v-if="proposal.contact?.id"
              :to="
                accountScopedRoute('contacts_edit', {
                  contactId: proposal.contact.id,
                })
              "
              class="rounded-sm text-n-brand hover:underline focus-visible:outline focus-visible:outline-2 focus-visible:outline-n-brand"
            >
              {{ proposal.contact.name }}
            </RouterLink>
            <template v-else>
              {{ proposal.contact?.name || t('PROPOSALS.COMMON.NONE') }}
            </template>
          </dd>
        </div>
        <div class="flex flex-col gap-0.5">
          <dt class="text-xs text-n-slate-11">
            {{ t('PROPOSALS.DETAIL.DEAL') }}
          </dt>
          <dd class="m-0 text-sm [overflow-wrap:anywhere] text-n-slate-12">
            <RouterLink
              v-if="proposal.deal?.id"
              :to="
                accountScopedRoute('crm_deal_detail_index', {
                  dealId: proposal.deal.id,
                })
              "
              class="rounded-sm text-n-brand hover:underline focus-visible:outline focus-visible:outline-2 focus-visible:outline-n-brand"
            >
              {{ proposal.deal.name }}
            </RouterLink>
            <template v-else>
              {{ proposal.deal?.name || t('PROPOSALS.COMMON.NONE') }}
            </template>
          </dd>
        </div>
        <div class="flex flex-col gap-0.5">
          <dt class="text-xs text-n-slate-11">
            {{ t('PROPOSALS.DETAIL.CREATED_BY') }}
          </dt>
          <dd class="m-0 text-sm [overflow-wrap:anywhere] text-n-slate-12">
            {{ proposal.createdBy?.name || t('PROPOSALS.COMMON.NONE') }}
          </dd>
        </div>
        <div class="flex flex-col gap-0.5">
          <dt class="text-xs text-n-slate-11">
            {{ t('PROPOSALS.DETAIL.CREATED_AT') }}
          </dt>
          <dd class="m-0 text-sm [overflow-wrap:anywhere] text-n-slate-12">
            {{ formatProposalDateTime(proposal.createdAt) }}
          </dd>
        </div>
        <div class="flex flex-col gap-0.5">
          <dt class="text-xs text-n-slate-11">
            {{ t('PROPOSALS.DETAIL.CURRENCY') }}
          </dt>
          <dd class="m-0 text-sm [overflow-wrap:anywhere] text-n-slate-12">
            {{ proposal.currency }}
          </dd>
        </div>
      </dl>

      <div
        v-if="publicUrl"
        class="flex flex-wrap items-center gap-2 py-3 border-y border-n-weak"
      >
        <Button
          variant="outline"
          color="slate"
          size="sm"
          icon="i-lucide-link"
          :label="t('PROPOSALS.DETAIL.COPY_LINK')"
          @click="copyPublicLink"
        />
        <Button
          variant="ghost"
          color="slate"
          size="xs"
          icon="i-lucide-external-link"
          :label="t('PROPOSALS.DETAIL.OPEN_LINK')"
          @click="openPublicLink"
        />
      </div>

      <div class="min-w-0 border-y border-n-weak">
        <RecordTable :label="t('PROPOSALS.FORM.ITEMS.TITLE')">
          <thead>
            <tr>
              <th class="text-start">
                {{ t('PROPOSALS.DETAIL.ITEMS.NAME') }}
              </th>
              <th class="text-end">
                {{ t('PROPOSALS.DETAIL.ITEMS.QUANTITY') }}
              </th>
              <th class="text-end">
                {{ t('PROPOSALS.DETAIL.ITEMS.UNIT_PRICE') }}
              </th>
              <th class="text-end">
                {{ t('PROPOSALS.DETAIL.ITEMS.DISCOUNT') }}
              </th>
              <th class="text-end">
                {{ t('PROPOSALS.DETAIL.ITEMS.TOTAL') }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="item in items" :key="item.id">
              <td>
                <span class="text-n-slate-12">{{ item.name }}</span>
                <p v-if="item.description" class="mb-0 text-xs text-n-slate-11">
                  {{ item.description }}
                </p>
              </td>
              <td class="text-end tabular-nums text-n-slate-12">
                {{ item.quantity }}
              </td>
              <td
                class="text-end whitespace-nowrap tabular-nums text-n-slate-12"
              >
                {{ formatProposalCurrency(item.unitPrice, proposal.currency) }}
              </td>
              <td
                class="text-end whitespace-nowrap tabular-nums text-n-slate-12"
              >
                {{ formatProposalCurrency(item.discount, proposal.currency) }}
              </td>
              <td
                class="text-end whitespace-nowrap tabular-nums text-n-slate-12"
              >
                {{ formatProposalCurrency(lineTotal(item), proposal.currency) }}
              </td>
            </tr>
          </tbody>
        </RecordTable>

        <div
          class="flex flex-col gap-1 p-4 border-t border-n-weak ms-auto w-full max-w-xs"
        >
          <div
            class="flex flex-wrap items-center justify-between gap-x-4 text-sm"
          >
            <span class="text-n-slate-11">
              {{ t('PROPOSALS.DETAIL.TOTALS.SUBTOTAL') }}
            </span>
            <span class="tabular-nums [overflow-wrap:anywhere] text-n-slate-12">
              {{ formatProposalCurrency(proposal.subtotal, proposal.currency) }}
            </span>
          </div>
          <div
            class="flex flex-wrap items-center justify-between gap-x-4 text-sm"
          >
            <span class="text-n-slate-11">
              {{ t('PROPOSALS.DETAIL.TOTALS.DISCOUNT') }}
            </span>
            <span class="tabular-nums [overflow-wrap:anywhere] text-n-slate-12">
              {{ formatProposalCurrency(discountAmount, proposal.currency) }}
            </span>
          </div>
          <div
            class="flex flex-wrap items-center justify-between gap-x-4 pt-2 mt-1 text-base font-semibold border-t border-n-weak"
          >
            <span class="text-n-slate-12">
              {{ t('PROPOSALS.DETAIL.TOTALS.TOTAL') }}
            </span>
            <span class="tabular-nums [overflow-wrap:anywhere] text-n-slate-12">
              {{ formatProposalCurrency(proposal.total, proposal.currency) }}
            </span>
          </div>
          <template v-if="paidAmount > 0">
            <div
              class="flex flex-wrap items-center justify-between gap-x-4 text-sm"
            >
              <span class="text-n-slate-11">
                {{ t('PROPOSALS.DETAIL.TOTALS.PAID') }}
              </span>
              <span
                class="tabular-nums [overflow-wrap:anywhere] text-n-teal-11"
              >
                {{ formatProposalCurrency(paidAmount, proposal.currency) }}
              </span>
            </div>
            <div
              class="flex flex-wrap items-center justify-between gap-x-4 text-sm font-medium"
            >
              <span class="text-n-slate-12">
                {{ t('PROPOSALS.DETAIL.TOTALS.REMAINING') }}
              </span>
              <span
                class="tabular-nums [overflow-wrap:anywhere] text-n-slate-12"
              >
                {{ formatProposalCurrency(remainingAmount, proposal.currency) }}
              </span>
            </div>
          </template>
        </div>
      </div>

      <div
        v-if="proposal.notes"
        class="flex flex-col gap-1 py-3 border-b border-n-weak"
      >
        <span class="text-xs text-n-slate-11">
          {{ t('PROPOSALS.DETAIL.NOTES') }}
        </span>
        <p class="mb-0 text-sm whitespace-pre-wrap text-n-slate-12">
          {{ proposal.notes }}
        </p>
      </div>

      <div
        v-if="proposal.terms"
        class="flex flex-col gap-1 py-3 border-b border-n-weak"
      >
        <span class="text-xs text-n-slate-11">
          {{ t('PROPOSALS.DETAIL.TERMS') }}
        </span>
        <p class="mb-0 text-sm whitespace-pre-wrap text-n-slate-12">
          {{ proposal.terms }}
        </p>
      </div>

      <dl
        v-if="proposal.sentAt || proposal.acceptedAt || proposal.rejectedAt"
        class="grid gap-x-6 gap-y-3 py-3 sm:grid-cols-3"
      >
        <div v-if="proposal.sentAt">
          <dt class="text-xs text-n-slate-11">
            {{ t('PROPOSALS.STATUSES.SENT') }}
          </dt>
          <dd class="m-0 text-sm tabular-nums text-n-slate-12">
            {{ formatProposalDateTime(proposal.sentAt) }}
          </dd>
        </div>
        <div v-if="proposal.acceptedAt">
          <dt class="text-xs text-n-slate-11">
            {{ t('PROPOSALS.STATUSES.ACCEPTED') }}
          </dt>
          <dd class="m-0 text-sm tabular-nums text-n-slate-12">
            {{ formatProposalDateTime(proposal.acceptedAt) }}
          </dd>
        </div>
        <div v-if="proposal.rejectedAt">
          <dt class="text-xs text-n-slate-11">
            {{ t('PROPOSALS.STATUSES.REJECTED') }}
          </dt>
          <dd class="m-0 text-sm tabular-nums text-n-slate-12">
            {{ formatProposalDateTime(proposal.rejectedAt) }}
          </dd>
        </div>
      </dl>
    </div>

    <PixChargeFormDialog
      ref="pixFormRef"
      proposal-bound
      :is-submitting="isPixSubmitting"
      :receiver="receiver"
      @submit="handlePixSubmit"
    />

    <ProposalEmailDialog
      ref="emailFormRef"
      :is-submitting="isEmailSubmitting"
      @submit="handleEmailSubmit"
    />
  </ModulePageLayout>
</template>
