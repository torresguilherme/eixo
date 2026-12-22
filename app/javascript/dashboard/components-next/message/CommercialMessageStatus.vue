<script setup>
import { useI18n } from 'vue-i18n';
import { useAccount } from 'dashboard/composables/useAccount';

defineProps({ references: { type: Array, required: true } });

const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const isProposal = reference => reference.type === 'proposal';
const location = reference =>
  isProposal(reference)
    ? accountScopedRoute('proposal_detail_index', { proposalId: reference.id })
    : accountScopedRoute('pix_detail_index', { chargeId: reference.id });
const status = reference => {
  if (reference.overdue) return t('PIX.DETAIL.OVERDUE');
  const namespace = isProposal(reference) ? 'PROPOSALS' : 'PIX';
  return t(`${namespace}.STATUSES.${reference.status.toUpperCase()}`);
};
</script>

<template>
  <div class="col-span-full flex flex-wrap justify-end gap-x-2 px-2 text-xs">
    <template
      v-for="reference in references"
      :key="`${reference.type}:${reference.id}`"
    >
      <RouterLink
        v-if="reference.available"
        :to="location(reference)"
        class="py-1 text-n-brand hover:underline"
      >
        {{
          t(
            isProposal(reference)
              ? 'COMMERCIAL_CONTEXT.MESSAGE_PROPOSAL'
              : 'COMMERCIAL_CONTEXT.MESSAGE_PIX',
            { status: status(reference) }
          )
        }}
      </RouterLink>
      <span v-else class="py-1 text-n-slate-11">{{
        t('COMMERCIAL_CONTEXT.UNAVAILABLE')
      }}</span>
    </template>
  </div>
</template>
