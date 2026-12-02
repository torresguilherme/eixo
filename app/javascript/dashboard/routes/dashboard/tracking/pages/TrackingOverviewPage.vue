<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAlert } from 'dashboard/composables';
import { useTrackingOverviewStore } from 'dashboard/stores/tracking/overview';
import {
  formatTrackingCurrency,
  formatTrackingDate,
  WINDOW_OPTIONS,
} from 'dashboard/helper/tracking/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

import TrackingPageLayout from '../components/TrackingPageLayout.vue';
import ChannelBadge from '../components/ChannelBadge.vue';

const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute } = useAccount();

const overviewStore = useTrackingOverviewStore();

const windowDays = ref(30);

const summary = computed(() => overviewStore.getOverview);
const uiFlags = computed(() => overviewStore.getUIFlags);
const isLoading = computed(() => uiFlags.value.fetching);
const hasData = computed(() => Boolean(summary.value));

const totals = computed(() => summary.value?.totals || {});
const series = computed(() => summary.value?.series || []);
const channels = computed(() => summary.value?.channels || []);
const campaigns = computed(() => summary.value?.campaigns || []);
const links = computed(() => summary.value?.links || []);

const windowOptions = computed(() =>
  WINDOW_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const investment = computed(() => Number(totals.value.investment) || 0);
const leads = computed(() => Number(totals.value.leads) || 0);
const sales = computed(() => Number(totals.value.sales) || 0);
const revenue = computed(() => Number(totals.value.revenue) || 0);

const ratio = (numerator, denominator) => {
  const divisor = Number(denominator);
  if (!divisor) return null;
  return Number(numerator) / divisor;
};

const cpl = computed(() => ratio(investment.value, leads.value));
const cpa = computed(() => ratio(investment.value, sales.value));
const roas = computed(() => ratio(revenue.value, investment.value));

const formatCount = value =>
  new Intl.NumberFormat('pt-BR').format(Number(value) || 0);
const formatMoney = (value, currency) =>
  value === null ? '—' : formatTrackingCurrency(value, currency);
const formatRoas = value => (value === null ? '—' : Number(value).toFixed(2));

const fetchOverview = async () => {
  try {
    await overviewStore.fetch({ days: windowDays.value });
  } catch (error) {
    useAlert(error.message || t('TRACKING.COMMON.GENERIC_ERROR'));
  }
};

const copyUrl = async redirectPath => {
  try {
    await navigator.clipboard.writeText(
      `${window.location.origin}${redirectPath}`
    );
    useAlert(t('TRACKING.COMMON.COPIED'));
  } catch {
    useAlert(t('TRACKING.COMMON.GENERIC_ERROR'));
  }
};

const goToLinks = () => router.push(accountScopedRoute('tracking_links_index'));

watch(windowDays, fetchOverview);

onMounted(fetchOverview);
</script>

<template>
  <TrackingPageLayout
    :overline="t('TRACKING.NAV.TITLE')"
    :title="t('TRACKING.OVERVIEW.TITLE')"
    :subtitle="t('TRACKING.OVERVIEW.SUBTITLE')"
  >
    <template #actions>
      <Select
        v-model="windowDays"
        :options="windowOptions"
        :aria-label="t('TRACKING.OVERVIEW.TITLE')"
      />
    </template>

    <div
      v-if="isLoading && !hasData"
      class="flex items-center justify-center h-full"
    >
      <Spinner />
    </div>

    <EmptyStateLayout
      v-else-if="!hasData"
      :title="t('TRACKING.OVERVIEW.EMPTY')"
      :subtitle="t('TRACKING.OVERVIEW.EMPTY_SUBTITLE')"
      :show-backdrop="false"
    />

    <div v-else class="flex flex-col gap-6 p-6">
      <div class="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <div
          class="flex flex-col gap-1 p-4 border rounded-xl border-n-weak bg-n-solid-1"
        >
          <span class="text-xs truncate text-n-slate-11">
            {{ t('TRACKING.OVERVIEW.TOTALS.INVESTMENT') }}
          </span>
          <span class="text-xl font-medium tabular-nums text-n-slate-12">
            {{ formatTrackingCurrency(investment) }}
          </span>
        </div>

        <div
          class="flex flex-col gap-1 p-4 border rounded-xl border-n-weak bg-n-solid-1"
        >
          <span class="text-xs truncate text-n-slate-11">
            {{ t('TRACKING.OVERVIEW.TOTALS.LEADS') }}
          </span>
          <span class="text-xl font-medium tabular-nums text-n-slate-12">
            {{ formatCount(leads) }}
          </span>
          <span class="text-xs text-n-slate-11 tabular-nums">
            {{ t('TRACKING.OVERVIEW.TOTALS.CPL') }}:
            {{ formatMoney(cpl) }}
          </span>
        </div>

        <div
          class="flex flex-col gap-1 p-4 border rounded-xl border-n-weak bg-n-solid-1"
        >
          <span class="text-xs truncate text-n-slate-11">
            {{ t('TRACKING.OVERVIEW.TOTALS.SALES') }}
          </span>
          <span class="text-xl font-medium tabular-nums text-n-slate-12">
            {{ formatCount(sales) }}
          </span>
          <span class="text-xs text-n-slate-11 tabular-nums">
            {{ t('TRACKING.OVERVIEW.TOTALS.CPA') }}:
            {{ formatMoney(cpa) }}
          </span>
        </div>

        <div
          class="flex flex-col gap-1 p-4 border rounded-xl border-n-weak bg-n-solid-1"
        >
          <span class="text-xs truncate text-n-slate-11">
            {{ t('TRACKING.OVERVIEW.TOTALS.REVENUE') }}
          </span>
          <span class="text-xl font-medium tabular-nums text-n-slate-12">
            {{ formatTrackingCurrency(revenue) }}
          </span>
          <span class="text-xs text-n-slate-11 tabular-nums">
            {{ t('TRACKING.OVERVIEW.TOTALS.ROAS') }}: {{ formatRoas(roas) }}
          </span>
        </div>
      </div>

      <section class="p-6 border rounded-xl border-n-weak bg-n-solid-1">
        <h3 class="mb-4 text-base font-medium text-n-slate-12">
          {{ t('TRACKING.OVERVIEW.SERIES.TITLE') }}
        </h3>
        <div class="overflow-auto">
          <table class="w-full text-sm border-separate border-spacing-0">
            <thead>
              <tr class="text-n-slate-11">
                <th class="px-4 py-2 font-medium text-start">
                  {{ t('TRACKING.OVERVIEW.SERIES.DATE') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.SERIES.CLICKS') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.SERIES.LEADS') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.SERIES.SALES') }}
                </th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="row in series" :key="row.date">
                <td class="px-4 py-2 border-t border-n-weak text-n-slate-12">
                  {{ formatTrackingDate(row.date) }}
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatCount(row.clicks) }}
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatCount(row.leads) }}
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatCount(row.sales) }}
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section class="p-6 border rounded-xl border-n-weak bg-n-solid-1">
        <h3 class="mb-4 text-base font-medium text-n-slate-12">
          {{ t('TRACKING.OVERVIEW.CHANNELS.TITLE') }}
        </h3>
        <div class="overflow-auto">
          <table class="w-full text-sm border-separate border-spacing-0">
            <thead>
              <tr class="text-n-slate-11">
                <th class="px-4 py-2 font-medium text-start">
                  {{ t('TRACKING.OVERVIEW.CHANNELS.COLUMNS.CHANNEL') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.CHANNELS.COLUMNS.CLICKS') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.CHANNELS.COLUMNS.LEADS') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.CHANNELS.COLUMNS.SALES') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.CHANNELS.COLUMNS.REVENUE') }}
                </th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="row in channels" :key="row.channel">
                <td class="px-4 py-2 border-t border-n-weak">
                  <ChannelBadge :channel="row.channel" />
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatCount(row.clicks) }}
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatCount(row.leads) }}
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatCount(row.sales) }}
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatTrackingCurrency(row.revenue) }}
                </td>
              </tr>
              <tr v-if="!channels.length">
                <td
                  colspan="5"
                  class="px-4 py-4 text-center border-t border-n-weak text-n-slate-11"
                >
                  {{ t('TRACKING.OVERVIEW.CHANNELS.EMPTY') }}
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section class="p-6 border rounded-xl border-n-weak bg-n-solid-1">
        <h3 class="mb-4 text-base font-medium text-n-slate-12">
          {{ t('TRACKING.OVERVIEW.CAMPAIGNS.TITLE') }}
        </h3>
        <div class="overflow-auto">
          <table class="w-full text-sm border-separate border-spacing-0">
            <thead>
              <tr class="text-n-slate-11">
                <th class="px-4 py-2 font-medium text-start">
                  {{ t('TRACKING.OVERVIEW.CAMPAIGNS.COLUMNS.NAME') }}
                </th>
                <th class="px-4 py-2 font-medium text-start">
                  {{ t('TRACKING.OVERVIEW.CAMPAIGNS.COLUMNS.CHANNEL') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.CAMPAIGNS.COLUMNS.INVESTMENT') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.CAMPAIGNS.COLUMNS.LEADS') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.CAMPAIGNS.COLUMNS.SALES') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.CAMPAIGNS.COLUMNS.REVENUE') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.CAMPAIGNS.COLUMNS.ROAS') }}
                </th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="row in campaigns" :key="row.id">
                <td
                  class="px-4 py-2 border-t border-n-weak font-medium text-n-slate-12"
                >
                  {{ row.name }}
                </td>
                <td class="px-4 py-2 border-t border-n-weak">
                  <ChannelBadge :channel="row.channel" />
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatTrackingCurrency(row.investment, row.currency) }}
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatCount(row.leads) }}
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatCount(row.sales) }}
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatTrackingCurrency(row.revenue, row.currency) }}
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatRoas(row.roas) }}
                </td>
              </tr>
              <tr v-if="!campaigns.length">
                <td
                  colspan="7"
                  class="px-4 py-4 text-center border-t border-n-weak text-n-slate-11"
                >
                  {{ t('TRACKING.OVERVIEW.CAMPAIGNS.EMPTY') }}
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section class="p-6 border rounded-xl border-n-weak bg-n-solid-1">
        <h3 class="mb-4 text-base font-medium text-n-slate-12">
          {{ t('TRACKING.OVERVIEW.LINKS.TITLE') }}
        </h3>
        <div class="overflow-auto">
          <table class="w-full text-sm border-separate border-spacing-0">
            <thead>
              <tr class="text-n-slate-11">
                <th class="px-4 py-2 font-medium text-start">
                  {{ t('TRACKING.OVERVIEW.LINKS.COLUMNS.NAME') }}
                </th>
                <th class="px-4 py-2 font-medium text-start">
                  {{ t('TRACKING.OVERVIEW.LINKS.COLUMNS.CHANNEL') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.LINKS.COLUMNS.CLICKS') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.LINKS.COLUMNS.LEADS') }}
                </th>
                <th class="px-4 py-2 font-medium text-end">
                  {{ t('TRACKING.OVERVIEW.LINKS.COLUMNS.INVESTMENT') }}
                </th>
                <th class="w-24 px-4 py-2" />
              </tr>
            </thead>
            <tbody>
              <tr v-for="row in links" :key="row.id">
                <td
                  class="px-4 py-2 border-t border-n-weak font-medium text-n-slate-12"
                >
                  {{ row.name }}
                </td>
                <td class="px-4 py-2 border-t border-n-weak">
                  <ChannelBadge :channel="row.channel" />
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatCount(row.clicks) }}
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatCount(row.leads) }}
                </td>
                <td
                  class="px-4 py-2 border-t border-n-weak text-end tabular-nums text-n-slate-12"
                >
                  {{ formatTrackingCurrency(row.investment) }}
                </td>
                <td class="px-4 py-2 border-t border-n-weak">
                  <div class="flex items-center justify-end gap-1">
                    <Button
                      variant="ghost"
                      color="slate"
                      size="xs"
                      icon="i-lucide-copy"
                      :aria-label="t('TRACKING.LINKS.COPY_URL')"
                      @click="copyUrl(row.redirectPath)"
                    />
                    <Button
                      variant="ghost"
                      color="slate"
                      size="xs"
                      icon="i-lucide-external-link"
                      :aria-label="t('TRACKING.OVERVIEW.LINKS.VIEW_ALL')"
                      @click="goToLinks"
                    />
                  </div>
                </td>
              </tr>
              <tr v-if="!links.length">
                <td
                  colspan="6"
                  class="px-4 py-4 text-center border-t border-n-weak text-n-slate-11"
                >
                  {{ t('TRACKING.OVERVIEW.LINKS.EMPTY') }}
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>
    </div>
  </TrackingPageLayout>
</template>
