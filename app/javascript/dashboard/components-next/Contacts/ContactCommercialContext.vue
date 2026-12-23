<script setup>
import { computed, toRefs } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAccount } from 'dashboard/composables/useAccount';
import { useFinanceAccess } from 'dashboard/composables/useFinanceAccess';
import { useCommercialContext } from 'dashboard/composables/crm/useCommercialContext';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';
import Button from 'dashboard/components-next/button/Button.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import CommercialNextStep from './CommercialNextStep.vue';
import CommercialTimeline from './CommercialTimeline.vue';

const props = defineProps({
  accountId: { type: [Number, String], required: true },
  contactId: { type: [Number, String], required: true },
  conversationId: { type: [Number, String], default: null },
});
const { t, locale } = useI18n();
const { accountScopedRoute } = useAccount();
const { canViewFinance } = useFinanceAccess();
const { accountId, contactId, conversationId } = toRefs(props);
const {
  context,
  active,
  isPending,
  isSelecting,
  isError,
  refresh,
  selectDeal,
} = useCommercialContext({ accountId, contactId, conversationId });

const dealRoute = (dealId, query) =>
  accountScopedRoute('crm_deal_detail_index', { dealId }, query);

const formatMoney = (amount, currency) =>
  formatDealValue(amount, currency, locale.value.replace('_', '-'));

const records = computed(() => {
  const { proposals, pixCharges, receivables } = active.value || {};
  return [
    {
      label: t('COMMERCIAL_CONTEXT.PROPOSALS'),
      items: (proposals || []).map(proposal => ({
        id: proposal.id,
        title: proposal.title,
        status: t(`PROPOSALS.STATUSES.${proposal.status.toUpperCase()}`),
        value: formatMoney(proposal.total, proposal.currency),
        to: accountScopedRoute(
          'proposal_detail_index',
          { proposalId: proposal.id },
          { conversationId: conversationId.value ?? undefined }
        ),
      })),
    },
    {
      label: t('COMMERCIAL_CONTEXT.CHARGES'),
      items: (pixCharges || []).map(charge => ({
        id: charge.id,
        title:
          charge.description ||
          t('COMMERCIAL_CONTEXT.CHARGE', { id: charge.id }),
        status: charge.overdue
          ? t('PIX.DETAIL.OVERDUE')
          : t(`PIX.STATUSES.${charge.status.toUpperCase()}`),
        value: formatMoney(charge.amount, 'BRL'),
        to: accountScopedRoute(
          'pix_detail_index',
          { chargeId: charge.id },
          { conversationId: conversationId.value ?? undefined }
        ),
        charge,
      })),
    },
    {
      label: t('COMMERCIAL_CONTEXT.RECEIVABLES'),
      items: (receivables || []).map(entry => ({
        id: entry.id,
        title: entry.description,
        status: t(`FINANCE.STATUSES.${entry.status.toUpperCase()}`),
        value: formatMoney(entry.amount, entry.currency),
        to: canViewFinance.value
          ? accountScopedRoute('finance_transaction_index', {
              transactionId: entry.id,
            })
          : null,
      })),
    },
  ].filter(group => group.items.length);
});

const paymentRows = computed(() => {
  const payment = active.value?.payment;
  if (!payment || !(context.value.modules.pix || context.value.modules.finance))
    return [];
  return [
    { label: t('COMMERCIAL_CONTEXT.RECEIVED'), value: payment.paidAmount },
    {
      label: t('COMMERCIAL_CONTEXT.REMAINING'),
      value: payment.remainingAmount,
    },
  ].map(row => ({
    ...row,
    value: formatMoney(row.value, payment.currency),
  }));
});
</script>

<template>
  <div class="flex min-w-0 flex-col gap-3 p-3" :aria-busy="isPending">
    <div v-if="isError" class="flex flex-wrap items-center gap-2" role="alert">
      <p class="mb-0 text-sm text-n-ruby-11">
        {{ t('COMMERCIAL_CONTEXT.LOAD_ERROR') }}
      </p>
      <Button
        xs
        slate
        faded
        :label="t('COMMERCIAL_CONTEXT.RETRY')"
        @click="refresh"
      />
    </div>
    <div v-else-if="!context" class="flex justify-center py-2" role="status">
      <Spinner />
      <span class="sr-only">{{ t('COMMERCIAL_CONTEXT.LOADING') }}</span>
    </div>
    <template v-else>
      <label
        v-if="context.deals.length > 1"
        class="flex min-w-0 flex-col gap-1 text-xs text-n-slate-11"
      >
        {{ t('COMMERCIAL_CONTEXT.SELECT_DEAL') }}
        <select
          :aria-label="t('COMMERCIAL_CONTEXT.SELECT_DEAL')"
          :value="context.activeDealId"
          :disabled="isPending"
          class="mb-0 min-w-0 rounded-md border border-n-weak bg-n-alpha-1 text-sm text-n-slate-12"
          @change="selectDeal(Number($event.target.value))"
        >
          <option v-for="deal in context.deals" :key="deal.id" :value="deal.id">
            {{ deal.name }}
          </option>
        </select>
      </label>
      <p v-if="isSelecting" role="status" class="mb-0 text-sm text-n-slate-11">
        {{ t('COMMERCIAL_CONTEXT.LOADING') }}
      </p>
      <template v-else-if="active">
        <div
          class="flex flex-wrap items-baseline justify-between gap-x-2 gap-y-1"
        >
          <RouterLink
            :to="dealRoute(active.deal.id)"
            class="min-w-0 break-words text-sm font-semibold text-n-brand hover:underline"
          >
            {{ active.deal.name }}
          </RouterLink>
          <span class="text-sm font-semibold tabular-nums text-n-slate-12">
            {{ formatMoney(active.deal.value, active.deal.currency) }}
          </span>
        </div>
        <dl class="m-0 grid min-w-0 grid-cols-2 gap-x-2 gap-y-1 text-xs">
          <div class="min-w-0">
            <dt class="font-normal text-n-slate-11">
              {{ t('CONVERSATION_DEALS.STAGE') }}
            </dt>
            <dd class="m-0 break-words text-n-slate-12">
              {{ active.deal.stage?.name }}
            </dd>
          </div>
          <div class="min-w-0">
            <dt class="font-normal text-n-slate-11">
              {{ t('COMMERCIAL_CONTEXT.OWNER') }}
            </dt>
            <dd class="m-0 break-words text-n-slate-12">
              {{
                active.deal.assignee?.name || t('COMMERCIAL_CONTEXT.UNASSIGNED')
              }}
            </dd>
          </div>
          <div v-for="row in paymentRows" :key="row.label" class="min-w-0">
            <dt class="font-normal text-n-slate-11">{{ row.label }}</dt>
            <dd class="m-0 break-words tabular-nums text-n-slate-12">
              {{ row.value }}
            </dd>
          </div>
        </dl>
        <p
          v-if="active.paymentsVisible === false"
          class="mb-0 text-xs text-n-slate-11"
        >
          {{ t('COMMERCIAL_CONTEXT.PAYMENTS_PRIVATE') }}
        </p>
        <slot
          name="dealActions"
          :active="active"
          :refresh="refresh"
          :modules="context.modules"
        />
        <CommercialNextStep
          :active="active"
          :conversation-id="conversationId"
        />
        <div
          v-for="group in records"
          :key="group.label"
          class="min-w-0 border-t border-n-weak pt-2"
        >
          <h3 class="mb-1 text-xs font-medium text-n-slate-11">
            {{ group.label }}
          </h3>
          <ul class="m-0 list-none p-0 text-sm">
            <li v-for="item in group.items" :key="item.id">
              <component
                :is="item.to ? 'RouterLink' : 'div'"
                :to="item.to || undefined"
                class="flex flex-wrap items-baseline justify-between gap-x-2 py-1.5"
                :class="item.to ? 'text-n-brand hover:underline' : ''"
              >
                <span class="min-w-0 break-words">{{ item.title }}</span>
                <span class="text-xs text-n-slate-11">{{ item.status }}</span>
                <span class="text-xs tabular-nums text-n-slate-12">{{
                  item.value
                }}</span>
              </component>
              <slot
                v-if="item.charge"
                name="chargeAction"
                :charge="item.charge"
              />
            </li>
          </ul>
        </div>
      </template>
      <p v-else class="mb-0 text-sm text-n-slate-11">
        {{ t('CONVERSATION_DEALS.EMPTY') }}
      </p>
      <slot :active="active" :refresh="refresh" :select-deal="selectDeal" />
      <CommercialTimeline
        v-if="!isSelecting && conversationId && active?.recentEvents?.length"
        :events="active.recentEvents"
        :contact-id="contactId"
        compact
      />
    </template>
  </div>
</template>
