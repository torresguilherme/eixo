<script setup>
import { computed } from 'vue';
import Avatar from 'dashboard/components-next/avatar/Avatar.vue';
import { useLocale } from 'shared/composables/useLocale';
import DealStatusBadge from './DealStatusBadge.vue';
import AiScoreBadge from './AiScoreBadge.vue';
import {
  formatDealDate,
  formatDealValue,
} from 'dashboard/helper/crm/dealFormatters';
import { CRM_DEAL_STATUSES } from 'dashboard/helper/crm/constants';

const props = defineProps({
  deal: { type: Object, required: true },
});

const emit = defineEmits(['click']);

const { resolvedLocale } = useLocale();

const contactName = computed(
  () => props.deal.contact?.name || props.deal.contact?.email || ''
);
const companyName = computed(() => props.deal.company?.name || '');
const assignee = computed(() => props.deal.assignee || null);
const isClosed = computed(() => props.deal.status !== CRM_DEAL_STATUSES.OPEN);

const secondaryLine = computed(() =>
  [contactName.value, companyName.value].filter(Boolean).join(' · ')
);
</script>

<template>
  <article
    class="flex flex-col gap-2 p-3 transition-colors border rounded-lg cursor-pointer bg-n-solid-1 border-n-weak hover:border-n-slate-6"
    :class="{ 'crm-deal-locked': isClosed }"
    @click="emit('click', deal)"
  >
    <div class="flex items-start justify-between gap-2">
      <p class="mb-0 text-sm font-medium text-n-slate-12 line-clamp-2">
        {{ deal.name }}
      </p>
      <DealStatusBadge :status="deal.status" />
    </div>
    <p v-if="secondaryLine" class="mb-0 text-xs truncate text-n-slate-11">
      {{ secondaryLine }}
    </p>
    <div class="flex items-center justify-between gap-2">
      <span class="text-sm font-medium text-n-slate-12">
        {{ formatDealValue(deal.value, deal.currency) }}
      </span>
      <div class="flex items-center gap-1.5">
        <AiScoreBadge
          :score="deal.aiScore"
          :band="deal.aiScoreBand"
          :summary="deal.aiScoreSummary"
        />
        <Avatar
          v-if="assignee"
          :name="assignee.name"
          :src="assignee.thumbnail"
          :size="20"
          rounded-full
          hide-offline-status
        />
      </div>
    </div>
    <p class="mb-0 text-xs text-n-slate-10">
      {{ formatDealDate(deal.updatedAt, resolvedLocale) }}
    </p>
  </article>
</template>
