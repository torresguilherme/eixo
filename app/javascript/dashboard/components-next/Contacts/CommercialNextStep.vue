<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAccount } from 'dashboard/composables/useAccount';

const props = defineProps({
  active: { type: Object, required: true },
  conversationId: { type: [Number, String], default: null },
});
const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const step = computed(() => props.active.nextStep);
const title = computed(() => {
  const key = `COMMERCIAL_CONTEXT.NEXT.${step.value?.code?.toUpperCase()}`;
  const label = t(key);
  return label === key ? '' : label;
});
const action = computed(() => {
  const { code, data } = step.value || {};
  const { deal } = props.active;
  const query = { conversationId: props.conversationId ?? undefined };
  if (data?.proposalId) {
    return accountScopedRoute(
      'proposal_detail_index',
      { proposalId: data.proposalId },
      query
    );
  }
  if (data?.chargeId) {
    return accountScopedRoute(
      'pix_detail_index',
      { chargeId: data.chargeId },
      query
    );
  }
  if (data?.taskId) {
    return accountScopedRoute(
      'crm_deal_detail_index',
      { dealId: deal.id },
      { tab: 'tasks' }
    );
  }
  if (
    data?.canCharge ||
    ['payment_partial', 'payment_missing'].includes(code)
  ) {
    return accountScopedRoute(
      'crm_deal_detail_index',
      { dealId: deal.id },
      { tab: 'commercial' }
    );
  }
  if (code === 'post_sale') {
    return accountScopedRoute(
      'crm_deal_detail_index',
      { dealId: deal.id },
      { tab: 'tasks' }
    );
  }
  return null;
});
</script>

<template>
  <div v-if="title" class="min-w-0 border-s-2 border-n-brand ps-2.5">
    <h3 class="mb-0.5 text-xs font-medium text-n-slate-11">
      {{ t('COMMERCIAL_CONTEXT.NEXT_STEP') }}
    </h3>
    <RouterLink
      v-if="action"
      :to="action"
      class="break-words text-sm font-medium text-n-brand hover:underline"
    >
      {{ title }}
    </RouterLink>
    <p v-else class="mb-0 break-words text-sm text-n-slate-12">{{ title }}</p>
  </div>
</template>
