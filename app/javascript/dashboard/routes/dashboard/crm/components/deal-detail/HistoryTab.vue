<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import camelcaseKeys from 'camelcase-keys';
import { useAlert } from 'dashboard/composables';
import CrmDealStageChangesAPI from 'dashboard/api/crm/dealStageChanges';
import { formatDealDateTime } from 'dashboard/helper/crm/dealFormatters';
import { CRM_DEAL_STATUSES } from 'dashboard/helper/crm/constants';

import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import DealStatusBadge from '../DealStatusBadge.vue';

const props = defineProps({
  deal: { type: Object, required: true },
});

const { t } = useI18n();

const changes = ref([]);
const uiFlags = ref({ fetching: false });

const hasChanges = computed(() => changes.value.length > 0);

// The endpoint returns the raw transitions; the icon and label depend on which
// states the deal moved between, so derive them once per change here.
const toTimelineEntry = change => {
  const { fromStatus, toStatus } = change;
  let type = 'STAGE_CHANGED';
  let icon = 'i-lucide-git-branch';

  if (toStatus === CRM_DEAL_STATUSES.WON) {
    type = 'WON';
    icon = 'i-lucide-trophy';
  } else if (toStatus === CRM_DEAL_STATUSES.LOST) {
    type = 'LOST';
    icon = 'i-lucide-circle-x';
  } else if (
    fromStatus !== CRM_DEAL_STATUSES.OPEN &&
    toStatus === CRM_DEAL_STATUSES.OPEN
  ) {
    type = 'REOPENED';
    icon = 'i-lucide-rotate-ccw';
  }

  const stages = [change.fromStageName, change.toStageName].filter(Boolean);
  return {
    id: change.id,
    icon,
    label: t(`CRM.DEAL_DETAIL.HISTORY.${type}`),
    stage: stages.length ? stages.join(' → ') : '',
    actor: change.changedByName,
    note: change.note,
    at: change.changedAt,
  };
};

const fetchChanges = async () => {
  uiFlags.value = { ...uiFlags.value, fetching: true };
  try {
    const { data } = await CrmDealStageChangesAPI.get(props.deal.id);
    changes.value = camelcaseKeys(data.payload || [], { deep: true }).map(
      toTimelineEntry
    );
  } catch {
    useAlert(t('CRM.DEAL_DETAIL.HISTORY.LOAD_ERROR'));
  } finally {
    uiFlags.value = { ...uiFlags.value, fetching: false };
  }
};

onMounted(fetchChanges);
watch(() => props.deal.id, fetchChanges);
</script>

<template>
  <section class="p-6 border rounded-xl border-n-weak bg-n-solid-1">
    <div class="flex items-center justify-between mb-4">
      <h3 class="mb-0 text-base font-medium text-n-slate-12">
        {{ t('CRM.DEAL_DETAIL.HISTORY.TITLE') }}
      </h3>
      <DealStatusBadge :status="deal.status" />
    </div>

    <div v-if="uiFlags.fetching" class="flex justify-center py-8">
      <Spinner />
    </div>

    <p
      v-else-if="!hasChanges"
      class="py-6 mb-0 text-sm text-n-slate-11"
    >
      {{ t('CRM.DEAL_DETAIL.HISTORY.EMPTY') }}
    </p>

    <ol v-else class="flex flex-col m-0 list-none">
      <li
        v-for="change in changes"
        :key="change.id"
        class="flex gap-3 pb-5 last:pb-0"
      >
        <span
          class="flex items-center justify-center rounded-full size-7 bg-n-alpha-2 text-n-slate-11 shrink-0"
        >
          <span :class="change.icon" class="size-3.5" />
        </span>
        <div class="flex flex-col min-w-0">
          <span class="text-sm text-n-slate-12">
            {{ change.label }}
            <template v-if="change.stage">· {{ change.stage }}</template>
          </span>
          <span class="text-xs text-n-slate-10">
            {{ formatDealDateTime(change.at) }}
            <template v-if="change.actor">
              · {{ t('CRM.DEAL_DETAIL.HISTORY.BY', { name: change.actor }) }}
            </template>
          </span>
          <span v-if="change.note" class="mt-1 text-xs text-n-slate-11">
            {{ change.note }}
          </span>
        </div>
      </li>
    </ol>
  </section>
</template>
