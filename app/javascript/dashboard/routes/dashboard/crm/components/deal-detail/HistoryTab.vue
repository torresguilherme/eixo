<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { useLocale } from 'shared/composables/useLocale';
import DealStatusBadge from '../DealStatusBadge.vue';
import { formatDealDateTime } from 'dashboard/helper/crm/dealFormatters';

const props = defineProps({
  deal: { type: Object, required: true },
});

const { t } = useI18n();
const { resolvedLocale } = useLocale();

// There is no stage-change history endpoint yet, so we surface the timestamps
// the deal payload already exposes plus its current stage.
const events = computed(() => {
  const deal = props.deal;
  return [
    {
      key: 'created',
      label: t('CRM.DEAL_DETAIL.HISTORY.CREATED'),
      at: deal.createdAt,
      icon: 'i-lucide-sparkles',
    },
    {
      key: 'stage',
      label: t('CRM.DEAL_DETAIL.HISTORY.CURRENT_STAGE'),
      at: deal.updatedAt,
      icon: 'i-lucide-git-branch',
      stage: deal.pipelineStage,
    },
    {
      key: 'activity',
      label: t('CRM.DEAL_DETAIL.HISTORY.LAST_ACTIVITY'),
      at: deal.lastActivityAt,
      icon: 'i-lucide-activity',
    },
    {
      key: 'updated',
      label: t('CRM.DEAL_DETAIL.HISTORY.UPDATED'),
      at: deal.updatedAt,
      icon: 'i-lucide-pencil',
    },
  ].filter(event => Boolean(event.at));
});
</script>

<template>
  <section class="p-6 border rounded-xl border-n-weak bg-n-solid-1">
    <div class="flex items-center justify-between mb-4">
      <h3 class="mb-0 text-base font-medium text-n-slate-12">
        {{ t('CRM.DEAL_DETAIL.HISTORY.TITLE') }}
      </h3>
      <DealStatusBadge :status="deal.status" />
    </div>

    <p v-if="!events.length" class="py-6 mb-0 text-sm text-n-slate-11">
      {{ t('CRM.DEAL_DETAIL.HISTORY.EMPTY') }}
    </p>

    <ol v-else class="flex flex-col m-0 list-none">
      <li
        v-for="event in events"
        :key="event.key"
        class="flex gap-3 pb-5 last:pb-0"
      >
        <span
          class="flex items-center justify-center rounded-full size-7 bg-n-alpha-2 text-n-slate-11 shrink-0"
        >
          <span :class="event.icon" class="size-3.5" />
        </span>
        <div class="flex flex-col min-w-0">
          <span class="text-sm text-n-slate-12">
            {{ event.label }}
            <template v-if="event.stage">· {{ event.stage.name }}</template>
          </span>
          <span class="text-xs text-n-slate-10">
            {{ formatDealDateTime(event.at, resolvedLocale) }}
          </span>
        </div>
      </li>
    </ol>

    <p class="mt-4 mb-0 text-xs text-n-slate-10">
      {{ t('CRM.DEAL_DETAIL.HISTORY.LIMITATION') }}
    </p>
  </section>
</template>
