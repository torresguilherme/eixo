<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useTrackingCampaignsStore } from 'dashboard/stores/tracking/campaigns';
import { useTrackingOverviewStore } from 'dashboard/stores/tracking/overview';
import {
  DEFAULT_TRACKING_CURRENCY,
  formatTrackingCurrency,
  PROVIDER_OPTIONS,
  STATUS_OPTIONS,
} from 'dashboard/helper/tracking/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

import TrackingPageLayout from '../components/TrackingPageLayout.vue';
import ChannelBadge from '../components/ChannelBadge.vue';
import CampaignFormDialog from '../components/CampaignFormDialog.vue';

const { t } = useI18n();
const { isAdmin } = useAdmin();

const campaignsStore = useTrackingCampaignsStore();
const overviewStore = useTrackingOverviewStore();

const formRef = ref(null);

const campaigns = computed(() => campaignsStore.getCampaigns);
const overview = computed(() => overviewStore.getOverview);
const uiFlags = computed(() => campaignsStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !campaigns.value.length
);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const metricsById = computed(() => {
  const map = new Map();
  (overview.value?.campaigns || []).forEach(row => map.set(row.id, row));
  return map;
});

// Overview metrics are the source of truth for spend/revenue; the campaign
// record only carries its own configuration.
const rows = computed(() =>
  campaigns.value.map(campaign => ({
    ...campaign,
    metrics: metricsById.value.get(campaign.id) || {},
  }))
);

const labelFor = (options, value) => {
  const option = options.find(item => item.value === value);
  return option ? t(option.labelKey) : value || '—';
};

const providerLabel = provider => labelFor(PROVIDER_OPTIONS, provider);
const statusLabel = status => labelFor(STATUS_OPTIONS, status);
const statusColor = status =>
  ({ active: 'teal', paused: 'amber', ended: 'slate' })[status] || 'slate';

const moneyOrDash = (value, currency) =>
  value === undefined || value === null
    ? '—'
    : formatTrackingCurrency(value, currency || DEFAULT_TRACKING_CURRENCY);

const countOrDash = value =>
  value === undefined || value === null ? '—' : value;
const roasOrDash = value =>
  value === undefined || value === null ? '—' : Number(value).toFixed(2);

const handleCreate = () => formRef.value?.open();
const handleEdit = campaign => formRef.value?.open({ campaign });

const buildCampaignPayload = form => ({
  tracking_campaign: {
    name: form.name,
    provider: form.provider || null,
    objective: form.objective || null,
    status: form.status || null,
    budget:
      form.budget === '' || form.budget === null ? null : Number(form.budget),
    spend: form.spend === '' || form.spend === null ? null : Number(form.spend),
    currency: form.currency || DEFAULT_TRACKING_CURRENCY,
    start_date: form.startDate || null,
    end_date: form.endDate || null,
    utm_source: form.utmSource || null,
    utm_medium: form.utmMedium || null,
    utm_campaign: form.utmCampaign || null,
    is_paid: Boolean(form.isPaid),
  },
});

const handleSubmit = async form => {
  try {
    const payload = buildCampaignPayload(form);
    if (form.id) await campaignsStore.update(form.id, payload);
    else await campaignsStore.create(payload);
    formRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('TRACKING.COMMON.GENERIC_ERROR'));
  }
};

const handleDelete = async campaign => {
  try {
    await campaignsStore.delete(campaign.id);
  } catch (error) {
    useAlert(error.message || t('TRACKING.COMMON.GENERIC_ERROR'));
  }
};

onMounted(async () => {
  try {
    await Promise.all([
      campaignsStore.get(),
      overviewStore.fetch({ days: 30 }),
    ]);
  } catch (error) {
    useAlert(error.message || t('TRACKING.COMMON.GENERIC_ERROR'));
  }
});
</script>

<template>
  <TrackingPageLayout
    :overline="t('TRACKING.NAV.TITLE')"
    :title="t('TRACKING.CAMPAIGNS.TITLE')"
    :subtitle="t('TRACKING.CAMPAIGNS.SUBTITLE')"
  >
    <template #actions>
      <Button
        v-if="isAdmin"
        color="blue"
        icon="i-lucide-plus"
        :label="t('TRACKING.CAMPAIGNS.NEW')"
        @click="handleCreate"
      />
    </template>

    <div v-if="isLoading" class="flex items-center justify-center h-full">
      <Spinner />
    </div>

    <EmptyStateLayout
      v-else-if="!campaigns.length"
      :title="t('TRACKING.CAMPAIGNS.EMPTY')"
      :subtitle="t('TRACKING.CAMPAIGNS.EMPTY_SUBTITLE')"
      :show-backdrop="false"
    >
      <template #actions>
        <Button
          v-if="isAdmin"
          color="blue"
          :label="t('TRACKING.CAMPAIGNS.NEW')"
          @click="handleCreate"
        />
      </template>
    </EmptyStateLayout>

    <table v-else class="w-full text-sm border-separate border-spacing-0">
      <thead class="sticky top-0 z-[1] bg-n-surface-1">
        <tr class="text-start text-n-slate-11">
          <th class="px-6 py-3 font-medium text-start">
            {{ t('TRACKING.CAMPAIGNS.COLUMNS.NAME') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
            {{ t('TRACKING.CAMPAIGNS.COLUMNS.PROVIDER') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
            {{ t('TRACKING.CAMPAIGNS.COLUMNS.CHANNEL') }}
          </th>
          <th class="px-4 py-3 font-medium text-start">
            {{ t('TRACKING.CAMPAIGNS.COLUMNS.STATUS') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-end xl:table-cell">
            {{ t('TRACKING.CAMPAIGNS.COLUMNS.BUDGET') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-end xl:table-cell">
            {{ t('TRACKING.CAMPAIGNS.COLUMNS.SPEND') }}
          </th>
          <th class="px-4 py-3 font-medium text-end">
            {{ t('TRACKING.CAMPAIGNS.COLUMNS.INVESTMENT') }}
          </th>
          <th class="px-4 py-3 font-medium text-end">
            {{ t('TRACKING.CAMPAIGNS.COLUMNS.LEADS') }}
          </th>
          <th class="px-4 py-3 font-medium text-end">
            {{ t('TRACKING.CAMPAIGNS.COLUMNS.SALES') }}
          </th>
          <th class="px-4 py-3 font-medium text-end">
            {{ t('TRACKING.CAMPAIGNS.COLUMNS.REVENUE') }}
          </th>
          <th class="px-4 py-3 font-medium text-end">
            {{ t('TRACKING.CAMPAIGNS.COLUMNS.ROAS') }}
          </th>
          <th v-if="isAdmin" class="w-24 px-4 py-3">
            {{ t('TRACKING.CAMPAIGNS.COLUMNS.ACTIONS') }}
          </th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="row in rows" :key="row.id" class="group">
          <td class="px-6 py-3 border-t border-n-weak">
            <span class="font-medium text-n-slate-12 line-clamp-1">
              {{ row.name }}
            </span>
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
            <span class="text-n-slate-11">
              {{ providerLabel(row.provider) }}
            </span>
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
            <ChannelBadge :channel="row.channel" />
          </td>
          <td class="px-4 py-3 border-t border-n-weak">
            <WootLabel
              compact
              :color="statusColor(row.status)"
              :label="statusLabel(row.status)"
            />
          </td>
          <td
            class="hidden px-4 py-3 border-t border-n-weak text-end whitespace-nowrap tabular-nums text-n-slate-11 xl:table-cell"
          >
            {{ moneyOrDash(row.budget, row.currency) }}
          </td>
          <td
            class="hidden px-4 py-3 border-t border-n-weak text-end whitespace-nowrap tabular-nums text-n-slate-11 xl:table-cell"
          >
            {{ moneyOrDash(row.spend, row.currency) }}
          </td>
          <td
            class="px-4 py-3 border-t border-n-weak text-end whitespace-nowrap tabular-nums text-n-slate-12"
          >
            {{ moneyOrDash(row.metrics.investment, row.currency) }}
          </td>
          <td
            class="px-4 py-3 border-t border-n-weak text-end tabular-nums text-n-slate-12"
          >
            {{ countOrDash(row.metrics.leads) }}
          </td>
          <td
            class="px-4 py-3 border-t border-n-weak text-end tabular-nums text-n-slate-12"
          >
            {{ countOrDash(row.metrics.sales) }}
          </td>
          <td
            class="px-4 py-3 border-t border-n-weak text-end whitespace-nowrap tabular-nums text-n-slate-12"
          >
            {{ moneyOrDash(row.metrics.revenue, row.currency) }}
          </td>
          <td
            class="px-4 py-3 border-t border-n-weak text-end tabular-nums text-n-slate-12"
          >
            {{ roasOrDash(row.metrics.roas) }}
          </td>
          <td v-if="isAdmin" class="px-4 py-3 border-t border-n-weak">
            <div class="flex items-center justify-end gap-1">
              <Button
                variant="ghost"
                color="slate"
                size="xs"
                icon="i-lucide-pencil"
                :aria-label="t('TRACKING.COMMON.EDIT')"
                @click="handleEdit(row)"
              />
              <ConfirmButton
                variant="ghost"
                color="slate"
                confirm-color="ruby"
                size="xs"
                icon="i-lucide-trash-2"
                :is-loading="isDeleting"
                :aria-label="t('TRACKING.COMMON.DELETE')"
                @click="handleDelete(row)"
              />
            </div>
          </td>
        </tr>
      </tbody>
    </table>

    <CampaignFormDialog
      ref="formRef"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
  </TrackingPageLayout>
</template>
