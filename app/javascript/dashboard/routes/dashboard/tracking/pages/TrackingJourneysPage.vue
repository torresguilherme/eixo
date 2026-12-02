<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useTrackingJourneysStore } from 'dashboard/stores/tracking/journeys';
import {
  formatTrackingCurrency,
  formatTrackingDateTime,
} from 'dashboard/helper/tracking/constants';

import Select from 'dashboard/components-next/select/Select.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

import TrackingPageLayout from '../components/TrackingPageLayout.vue';
import ChannelBadge from '../components/ChannelBadge.vue';

const { t } = useI18n();

const journeysStore = useTrackingJourneysStore();

const filter = ref('all');

const journeys = computed(() => journeysStore.getJourneys);
const uiFlags = computed(() => journeysStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !journeys.value.length
);

const filterOptions = computed(() => [
  { value: 'all', label: t('TRACKING.JOURNEYS.FILTER.ALL') },
  { value: 'won', label: t('TRACKING.JOURNEYS.FILTER.WITH_SALE') },
  { value: 'open', label: t('TRACKING.JOURNEYS.FILTER.WITHOUT_SALE') },
]);

const filteredJourneys = computed(() => {
  if (filter.value === 'won') return journeys.value.filter(row => row.won);
  if (filter.value === 'open') return journeys.value.filter(row => !row.won);
  return journeys.value;
});

const originLabel = row =>
  [row.source, row.medium, row.campaign].filter(Boolean).join(' / ') || '—';

const fetchJourneys = async () => {
  try {
    await journeysStore.get();
  } catch (error) {
    useAlert(error.message || t('TRACKING.COMMON.GENERIC_ERROR'));
  }
};

onMounted(fetchJourneys);
</script>

<template>
  <TrackingPageLayout
    :overline="t('TRACKING.NAV.TITLE')"
    :title="t('TRACKING.JOURNEYS.TITLE')"
    :subtitle="t('TRACKING.JOURNEYS.SUBTITLE')"
  >
    <div
      class="flex flex-wrap items-center gap-3 px-6 py-4 border-b border-n-weak"
    >
      <Select
        v-model="filter"
        :options="filterOptions"
        :aria-label="t('TRACKING.JOURNEYS.TITLE')"
      />
    </div>

    <div v-if="isLoading" class="flex items-center justify-center h-full">
      <Spinner />
    </div>

    <EmptyStateLayout
      v-else-if="!filteredJourneys.length"
      :title="t('TRACKING.JOURNEYS.EMPTY')"
      :subtitle="t('TRACKING.JOURNEYS.EMPTY_SUBTITLE')"
      :show-backdrop="false"
    />

    <table v-else class="w-full text-sm border-separate border-spacing-0">
      <thead class="sticky top-0 z-[1] bg-n-surface-1">
        <tr class="text-start text-n-slate-11">
          <th class="px-6 py-3 font-medium text-start">
            {{ t('TRACKING.JOURNEYS.COLUMNS.CONTACT') }}
          </th>
          <th class="px-4 py-3 font-medium text-start">
            {{ t('TRACKING.JOURNEYS.COLUMNS.CHANNEL') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
            {{ t('TRACKING.JOURNEYS.COLUMNS.ORIGIN') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
            {{ t('TRACKING.JOURNEYS.COLUMNS.CODE') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
            {{ t('TRACKING.JOURNEYS.COLUMNS.CLICKED') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
            {{ t('TRACKING.JOURNEYS.COLUMNS.FIRST_MESSAGE') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start 2xl:table-cell">
            {{ t('TRACKING.JOURNEYS.COLUMNS.FIRST_SALE') }}
          </th>
          <th class="px-4 py-3 font-medium text-end">
            {{ t('TRACKING.JOURNEYS.COLUMNS.REVENUE') }}
          </th>
          <th class="px-4 py-3 font-medium text-start">
            {{ t('TRACKING.JOURNEYS.COLUMNS.STATUS') }}
          </th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="row in filteredJourneys" :key="row.contactId" class="group">
          <td class="px-6 py-3 border-t border-n-weak">
            <div class="flex flex-col">
              <span class="font-medium text-n-slate-12 line-clamp-1">
                {{ row.name || '—' }}
              </span>
              <span v-if="row.phone" class="text-xs text-n-slate-11">
                {{ row.phone }}
              </span>
            </div>
          </td>
          <td class="px-4 py-3 border-t border-n-weak">
            <ChannelBadge :channel="row.channel" />
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
            <span class="text-n-slate-11 line-clamp-1">
              {{ originLabel(row) }}
            </span>
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
            <span class="text-n-slate-11">{{ row.ref || '—' }}</span>
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
            <span class="text-n-slate-11 whitespace-nowrap">
              {{ formatTrackingDateTime(row.clickAt) }}
            </span>
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
            <span class="text-n-slate-11 whitespace-nowrap">
              {{ formatTrackingDateTime(row.firstMessageAt) }}
            </span>
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak 2xl:table-cell">
            <span class="text-n-slate-11 whitespace-nowrap">
              {{ formatTrackingDateTime(row.firstSaleAt) }}
            </span>
          </td>
          <td
            class="px-4 py-3 border-t border-n-weak text-end whitespace-nowrap tabular-nums text-n-slate-12"
          >
            {{ formatTrackingCurrency(row.revenue) }}
          </td>
          <td class="px-4 py-3 border-t border-n-weak">
            <WootLabel
              compact
              :color="row.won ? 'teal' : 'slate'"
              :label="
                row.won
                  ? t('TRACKING.JOURNEYS.WON')
                  : t('TRACKING.JOURNEYS.OPEN')
              "
            />
          </td>
        </tr>
      </tbody>
    </table>
  </TrackingPageLayout>
</template>
