<script setup>
import { ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import camelcaseKeys from 'camelcase-keys';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import ProposalsAPI from 'dashboard/api/proposals/proposals';
import PixChargesAPI from 'dashboard/api/pix/charges';
import { formatProposalCurrency } from 'dashboard/helper/proposals/constants';
import Button from 'dashboard/components-next/button/Button.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import PaginationFooter from 'dashboard/components-next/pagination/PaginationFooter.vue';
import StatusBadge from '../../../proposals/components/StatusBadge.vue';
import CommercialPaymentRow from './CommercialPaymentRow.vue';

const props = defineProps({
  dealId: { type: Number, required: true },
  showProposals: { type: Boolean, required: true },
  showPix: { type: Boolean, required: true },
  showFinance: { type: Boolean, required: true },
});

const { t } = useI18n();
const { accountScopedRoute, accountId } = useAccount();
const { run, isPending } = useAbortableRequest();
const proposals = ref([]);
const charges = ref([]);
const proposalPage = ref(1);
const chargePage = ref(1);
const proposalCount = ref(0);
const chargeCount = ref(0);
const loadFailed = ref(false);
// A colleague's sale: who may not see its payments is told so, not "none".
const paymentsVisible = ref(true);
const pageSize = 25;

const load = async () => {
  loadFailed.value = false;
  try {
    const result = await run(signal => {
      const filters = { deal_id: props.dealId };
      return Promise.all([
        props.showProposals
          ? ProposalsAPI.get(
              { ...filters, page: proposalPage.value },
              { signal }
            )
          : null,
        props.showPix
          ? PixChargesAPI.get(
              { ...filters, page: chargePage.value },
              { signal }
            )
          : null,
      ]);
    });
    if (!result) return;
    const [proposalResponse, chargeResponse] = result;
    proposals.value = camelcaseKeys(proposalResponse?.data.payload || []);
    charges.value = camelcaseKeys(chargeResponse?.data.payload || []);
    proposalCount.value = proposalResponse?.data.meta.count || 0;
    chargeCount.value = chargeResponse?.data.meta.count || 0;
    paymentsVisible.value =
      chargeResponse?.data.meta.payments_visible !== false;
  } catch {
    loadFailed.value = true;
  }
};

const recordPayment = (chargeId, financeTransactionId) => {
  const charge = charges.value.find(item => item.id === chargeId);
  if (charge) charge.financeTransactionId = financeTransactionId;
};

watch(
  [
    accountId,
    () => props.dealId,
    () => props.showProposals,
    () => props.showPix,
    proposalPage,
    chargePage,
  ],
  load,
  { immediate: true }
);
</script>

<template>
  <div v-if="loadFailed" class="flex flex-wrap items-center gap-2">
    <p class="mb-0 text-sm text-n-ruby-11">
      {{ t('CRM.DEAL_DETAIL.COMMERCIAL.LOAD_ERROR') }}
    </p>
    <Button
      variant="ghost"
      :label="t('CRM.DEAL_DETAIL.COMMERCIAL.RETRY')"
      @click="load"
    />
  </div>
  <div v-else-if="isPending" class="flex justify-center py-6">
    <Spinner />
  </div>
  <div v-else class="grid gap-4 xl:grid-cols-2">
    <section
      v-if="showProposals"
      class="min-w-0 p-4 border rounded-lg border-n-weak"
    >
      <div class="flex flex-wrap items-center justify-between gap-2 mb-2">
        <h2 class="mb-0 text-base font-medium">
          {{ t('PROPOSALS.NAV.TITLE') }}
        </h2>
        <router-link
          :to="accountScopedRoute('proposal_new_index', {}, { dealId })"
          class="inline-flex items-center min-h-8 gap-1.5 text-sm font-medium text-n-blue-11 hover:underline"
        >
          <span class="i-lucide-plus size-4" />
          {{ t('PROPOSALS.FORM.CREATE_TITLE') }}
        </router-link>
      </div>
      <p v-if="!proposals.length" class="mb-0 text-sm text-n-slate-11">
        {{ t('CRM.DEAL_DETAIL.COMMERCIAL.NO_PROPOSALS') }}
      </p>
      <ul v-else class="p-0 m-0 list-none divide-y divide-n-weak">
        <li
          v-for="proposal in proposals"
          :key="proposal.id"
          class="flex flex-wrap items-center gap-2 py-3"
        >
          <router-link
            class="flex-1 min-w-0 text-sm break-words text-n-blue-11 hover:underline"
            :to="
              accountScopedRoute('proposal_detail_index', {
                proposalId: proposal.id,
              })
            "
          >
            {{ proposal.title }}
          </router-link>
          <span class="text-sm tabular-nums text-n-slate-11">
            {{ formatProposalCurrency(proposal.total, proposal.currency) }}
          </span>
          <StatusBadge :status="proposal.status" />
        </li>
      </ul>
      <PaginationFooter
        v-if="proposalCount > pageSize"
        :current-page="proposalPage"
        :total-items="proposalCount"
        :items-per-page="pageSize"
        @update:current-page="proposalPage = $event"
      />
    </section>
    <section v-if="showPix" class="min-w-0 p-4 border rounded-lg border-n-weak">
      <h2 class="mb-2 text-base font-medium">{{ t('PIX.NAV.TITLE') }}</h2>
      <p v-if="!charges.length" class="mb-0 text-sm text-n-slate-11">
        {{
          paymentsVisible
            ? t('CRM.DEAL_DETAIL.COMMERCIAL.NO_CHARGES')
            : t('COMMERCIAL_CONTEXT.PAYMENTS_PRIVATE')
        }}
      </p>
      <ul v-else class="p-0 m-0 list-none divide-y divide-n-weak">
        <CommercialPaymentRow
          v-for="charge in charges"
          :key="charge.id"
          :charge="charge"
          :show-finance="showFinance"
          @reconciled="recordPayment(charge.id, $event)"
        />
      </ul>
      <PaginationFooter
        v-if="chargeCount > pageSize"
        :current-page="chargePage"
        :total-items="chargeCount"
        :items-per-page="pageSize"
        @update:current-page="chargePage = $event"
      />
    </section>
  </div>
</template>
