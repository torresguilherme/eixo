<script setup>
import { useMapGetter } from 'dashboard/composables/store.js';
import { frontendURL } from 'dashboard/helper/URLHelper';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';

import CardLayout from 'dashboard/components-next/CardLayout.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import DealStatusBadge from 'dashboard/routes/dashboard/crm/components/DealStatusBadge.vue';
import SearchResultSection from './SearchResultSection.vue';

defineProps({
  deals: {
    type: Array,
    default: () => [],
  },
  query: {
    type: String,
    default: '',
  },
  isFetching: {
    type: Boolean,
    default: false,
  },
  showTitle: {
    type: Boolean,
    default: true,
  },
});

const accountId = useMapGetter('getCurrentAccountId');

const dealPath = id =>
  frontendURL(`accounts/${accountId.value}/crm/deals/${id}`);

// Who and where: contact or company, then the stage of the funnel.
const details = deal =>
  [deal.contact?.name || deal.company?.name, deal.pipelineStage?.name]
    .filter(Boolean)
    .join(' · ');
</script>

<template>
  <SearchResultSection
    :title="$t('SEARCH.SECTION.DEALS')"
    :empty="!deals.length"
    :query="query"
    :show-title="showTitle"
    :is-fetching="isFetching"
  >
    <ul v-if="deals.length" class="space-y-3 list-none">
      <li v-for="deal in deals" :key="deal.id">
        <router-link :to="dealPath(deal.id)">
          <CardLayout
            layout="row"
            class="[&>div]:justify-start [&>div]:px-4 [&>div]:py-3 [&>div]:items-start hover:bg-n-slate-2 dark:hover:bg-n-solid-3"
          >
            <Icon
              icon="i-lucide-handshake"
              class="mt-1.5 size-4 flex-shrink-0 text-n-slate-11"
            />
            <div class="min-w-0 flex flex-col items-start gap-1.5 w-full">
              <div
                class="flex items-center min-w-0 justify-between gap-2 w-full"
              >
                <h5
                  class="text-sm font-medium truncate min-w-0 text-n-slate-12 py-1"
                >
                  {{ deal.name }}
                </h5>
                <span
                  class="text-sm font-medium tabular-nums text-n-slate-12 flex-shrink-0"
                >
                  {{ formatDealValue(deal.value, deal.currency) }}
                </span>
              </div>
              <div class="flex items-center gap-2 min-w-0 w-full">
                <DealStatusBadge :status="deal.status" />
                <span
                  v-if="details(deal)"
                  class="text-sm truncate min-w-0 text-n-slate-11"
                >
                  {{ details(deal) }}
                </span>
              </div>
            </div>
          </CardLayout>
        </router-link>
      </li>
    </ul>
  </SearchResultSection>
</template>
