<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import camelcaseKeys from 'camelcase-keys';
import ContactsAPI from 'dashboard/api/contacts';
import { useAccount } from 'dashboard/composables/useAccount';
import { useFinanceAccess } from 'dashboard/composables/useFinanceAccess';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import Button from 'dashboard/components-next/button/Button.vue';

const props = defineProps({
  contactId: { type: [Number, String], required: true },
  events: { type: Array, default: null },
  compact: { type: Boolean, default: false },
});
const { t, locale } = useI18n();
const { accountId, accountScopedRoute } = useAccount();
const { canViewFinance } = useFinanceAccess();
const { run, abort, isPending } = useAbortableRequest();
const entries = ref([]);
const nextCursor = ref(null);
const isError = ref(false);
const textDates = computed(
  () =>
    new Intl.DateTimeFormat(locale.value.replace('_', '-'), {
      dateStyle: 'medium',
      timeStyle: 'short',
    })
);

const load = async ({ append = false } = {}) => {
  isError.value = false;
  try {
    const response = await run(signal =>
      ContactsAPI.getCommercialHistory(props.contactId, {
        before: append ? nextCursor.value : undefined,
        signal,
      })
    );
    if (!response) return;
    const rows = camelcaseKeys(response.data.payload, { deep: true });
    entries.value = append ? [...entries.value, ...rows] : rows;
    nextCursor.value = response.data.meta.next_cursor;
  } catch {
    isError.value = true;
  }
};
watch(
  [accountId, () => props.contactId, () => props.compact],
  () => {
    abort();
    entries.value = [];
    nextCursor.value = null;
    if (!props.compact) load();
  },
  { immediate: true }
);

const eventRoute = ({ data, dealId, kind }) => {
  if (data.proposalId)
    return accountScopedRoute('proposal_detail_index', {
      proposalId: data.proposalId,
    });
  if (data.transactionId)
    return canViewFinance.value
      ? accountScopedRoute('finance_transaction_index', {
          transactionId: data.transactionId,
        })
      : null;
  if (data.chargeId)
    return accountScopedRoute('pix_detail_index', { chargeId: data.chargeId });
  if (data.conversationId)
    return accountScopedRoute('inbox_conversation', {
      conversation_id: data.conversationId,
    });
  if (dealId)
    return accountScopedRoute(
      'crm_deal_detail_index',
      { dealId },
      { tab: kind.startsWith('task_') ? 'tasks' : 'history' }
    );
  return null;
};
const eventTitle = ({ kind, data }) => {
  if (
    kind === 'stage_changed' &&
    ['won', 'lost'].includes(data.status) &&
    data.status !== data.fromStatus
  ) {
    return t(`COMMERCIAL_CONTEXT.EVENT.DEAL_${data.status.toUpperCase()}`);
  }
  return t(`COMMERCIAL_CONTEXT.EVENT.${kind.toUpperCase()}`);
};
const eventDetail = ({ data }) =>
  data.to ||
  data.title ||
  data.name ||
  data.description ||
  data.preview ||
  data.inbox ||
  data.note;
const profileHistoryRoute = computed(() =>
  accountScopedRoute(
    'contacts_edit',
    { contactId: props.contactId },
    { tab: 'history' }
  )
);
</script>

<template>
  <section
    :class="compact ? 'border-t border-n-weak pt-2' : 'px-4 py-3'"
    :aria-busy="isPending"
  >
    <h3 v-if="compact" class="mb-1 text-xs font-medium text-n-slate-11">
      {{ t('COMMERCIAL_CONTEXT.RECENT') }}
    </h3>
    <ol
      v-if="(events || entries).length"
      class="m-0 list-none divide-y divide-n-weak p-0"
    >
      <li
        v-for="event in events || entries"
        :key="event.key"
        class="min-w-0 py-2"
      >
        <div
          class="flex flex-wrap items-baseline justify-between gap-x-2 text-xs"
        >
          <RouterLink
            v-if="eventRoute(event)"
            :to="eventRoute(event)"
            class="break-words font-medium text-n-brand hover:underline"
          >
            {{ eventTitle(event) }}
          </RouterLink>
          <span v-else class="font-medium text-n-slate-12">{{
            eventTitle(event)
          }}</span>
          <time
            :datetime="new Date(event.at * 1000).toISOString()"
            class="text-n-slate-11"
          >
            {{ textDates.format(event.at * 1000) }}
          </time>
        </div>
        <p
          v-if="eventDetail(event)"
          class="mb-0 mt-1 break-words text-xs text-n-slate-12"
        >
          {{ eventDetail(event) }}
        </p>
        <p
          v-if="event.data.by"
          class="mb-0 break-words text-xs text-n-slate-11"
        >
          {{ event.data.by }}
        </p>
      </li>
    </ol>
    <p v-if="isError" role="alert" class="mb-1 text-sm text-n-ruby-11">
      {{ t('COMMERCIAL_CONTEXT.HISTORY_ERROR') }}
    </p>
    <p v-else-if="isPending" role="status" class="mb-1 text-sm text-n-slate-11">
      {{ t('COMMERCIAL_CONTEXT.LOADING') }}
    </p>
    <p
      v-else-if="!compact && !entries.length"
      class="mb-0 text-sm text-n-slate-11"
    >
      {{ t('COMMERCIAL_CONTEXT.HISTORY_EMPTY') }}
    </p>
    <RouterLink
      v-if="compact"
      :to="profileHistoryRoute"
      class="inline-block py-1.5 text-sm text-n-brand hover:underline"
    >
      {{ t('COMMERCIAL_CONTEXT.VIEW_HISTORY') }}
    </RouterLink>
    <Button
      v-else-if="(nextCursor || isError) && !isPending"
      xs
      faded
      slate
      :label="
        t(isError ? 'COMMERCIAL_CONTEXT.RETRY' : 'COMMERCIAL_CONTEXT.MORE')
      "
      @click="load({ append: Boolean(nextCursor) })"
    />
  </section>
</template>
