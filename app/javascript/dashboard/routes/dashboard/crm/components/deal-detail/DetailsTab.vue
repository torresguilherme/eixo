<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { useLocale } from 'shared/composables/useLocale';
import DealStatusBadge from '../DealStatusBadge.vue';
import {
  formatDealDate,
  formatDealDateTime,
  formatDealValue,
  humanizeDealAttribute,
} from 'dashboard/helper/crm/dealFormatters';

const props = defineProps({
  deal: { type: Object, required: true },
});

const { t } = useI18n();
const { resolvedLocale } = useLocale();

const customAttributes = computed(() =>
  Object.entries(props.deal.customAttributes || {})
);

const fields = computed(() => {
  const deal = props.deal;
  return [
    { label: t('CRM.DEAL_DETAIL.FIELDS.NAME'), value: deal.name },
    {
      label: t('CRM.DEAL_DETAIL.FIELDS.VALUE'),
      value: formatDealValue(deal.value, deal.currency),
    },
    { label: t('CRM.DEAL_DETAIL.FIELDS.CURRENCY'), value: deal.currency || '—' },
    {
      label: t('CRM.DEAL_DETAIL.FIELDS.PROBABILITY'),
      value:
        deal.probability === null || deal.probability === undefined
          ? '—'
          : `${deal.probability}%`,
    },
    {
      label: t('CRM.DEAL_DETAIL.FIELDS.EXPECTED_CLOSE_DATE'),
      value: deal.expectedCloseDate
        ? formatDealDate(deal.expectedCloseDate, resolvedLocale.value)
        : '—',
    },
    { label: t('CRM.DEAL_DETAIL.FIELDS.SOURCE'), value: deal.source || '—' },
    {
      label: t('CRM.DEAL_DETAIL.FIELDS.PIPELINE'),
      value: deal.pipeline?.name || '—',
    },
    {
      label: t('CRM.DEAL_DETAIL.FIELDS.STAGE'),
      value: deal.pipelineStage?.name || '—',
    },
    {
      label: t('CRM.DEAL_DETAIL.FIELDS.CONTACT'),
      value: deal.contact?.name || deal.contact?.email || '—',
    },
    {
      label: t('CRM.DEAL_DETAIL.FIELDS.COMPANY'),
      value: deal.company?.name || '—',
    },
    {
      label: t('CRM.DEAL_DETAIL.FIELDS.OWNER'),
      value: deal.assignee?.name || t('CRM.COMMON.UNASSIGNED'),
    },
    {
      label: t('CRM.DEAL_DETAIL.FIELDS.LOSS_REASON'),
      value: deal.lostReason?.name || '—',
    },
    {
      label: t('CRM.DEAL_DETAIL.FIELDS.LOSS_NOTE'),
      value: deal.lossNote || '—',
    },
    {
      label: t('CRM.DEAL_DETAIL.FIELDS.CREATED_AT'),
      value: formatDealDateTime(deal.createdAt, resolvedLocale.value),
    },
    {
      label: t('CRM.DEAL_DETAIL.FIELDS.UPDATED_AT'),
      value: formatDealDateTime(deal.updatedAt, resolvedLocale.value),
    },
    {
      label: t('CRM.DEAL_DETAIL.FIELDS.LAST_ACTIVITY_AT'),
      value: deal.lastActivityAt
        ? formatDealDateTime(deal.lastActivityAt, resolvedLocale.value)
        : '—',
    },
  ];
});
</script>

<template>
  <section class="p-6 border rounded-xl border-n-weak bg-n-solid-1">
    <div class="flex items-center justify-between mb-4">
      <h3 class="mb-0 text-base font-medium text-n-slate-12">
        {{ t('CRM.DEAL_DETAIL.TABS.DETAILS') }}
      </h3>
      <DealStatusBadge :status="deal.status" />
    </div>

    <dl class="grid grid-cols-1 gap-x-8 gap-y-4 sm:grid-cols-2 lg:grid-cols-3">
      <div
        v-for="field in fields"
        :key="field.label"
        class="flex flex-col gap-1"
      >
        <dt class="text-xs text-n-slate-11">{{ field.label }}</dt>
        <dd class="mb-0 text-sm break-words text-n-slate-12">
          {{ field.value }}
        </dd>
      </div>
    </dl>

    <template v-if="customAttributes.length">
      <h4 class="mt-6 mb-3 text-sm font-medium text-n-slate-12">
        {{ t('CRM.DEAL_DETAIL.FIELDS.CUSTOM_ATTRIBUTES') }}
      </h4>
      <dl class="grid grid-cols-1 gap-x-8 gap-y-4 sm:grid-cols-2 lg:grid-cols-3">
        <div
          v-for="[key, value] in customAttributes"
          :key="key"
          class="flex flex-col gap-1"
        >
          <dt class="text-xs text-n-slate-11">
            {{ humanizeDealAttribute(key) }}
          </dt>
          <dd class="mb-0 text-sm break-words text-n-slate-12">{{ value }}</dd>
        </div>
      </dl>
    </template>
  </section>
</template>
