<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import camelcaseKeys from 'camelcase-keys';
import FinanceTransactionsAPI from 'dashboard/api/finance/transactions';
import {
  formatFinanceCurrency,
  formatFinanceDate,
  kindLabelKey,
  statusLabelKey,
} from 'dashboard/helper/finance/constants';
import { formatDealDateTime } from 'dashboard/helper/crm/dealFormatters';
import Button from 'dashboard/components-next/button/Button.vue';

// Who created, changed or deleted the entry and what the money fields were before and after.
// The list is read-only: it is the trace that lets a receipt be checked later.
const props = defineProps({
  transactionId: { type: [Number, String], required: true },
  // Changes when the entry changes, so the list shows the new line at once.
  version: { type: Number, default: 0 },
  currency: { type: String, default: '' },
});

const { t } = useI18n();
const changes = ref([]);
const state = ref('loading');

const FIELD_ORDER = [
  'amount',
  'status',
  'kind',
  'paidAt',
  'dueDate',
  'financeAccountId',
  'dealId',
  'contactId',
  'description',
];
const RELATION_FIELDS = ['financeAccountId', 'dealId', 'contactId'];

const load = async () => {
  state.value = 'loading';
  try {
    const { data } = await FinanceTransactionsAPI.history(props.transactionId);
    changes.value = camelcaseKeys(data.payload || [], { deep: true });
    state.value = 'ready';
  } catch {
    state.value = 'error';
  }
};

const fieldLabel = field => t(`FINANCE.HISTORY.FIELDS.${field}`);

const formatValue = (field, value) => {
  if (value === null || value === undefined || value === '')
    return t('FINANCE.HISTORY.EMPTY_VALUE');
  if (field === 'amount') return formatFinanceCurrency(value, props.currency);
  if (field === 'status') return t(statusLabelKey(value));
  if (field === 'kind') return t(kindLabelKey(value));
  if (field === 'dueDate') return formatFinanceDate(value);
  if (field === 'paidAt')
    return formatDealDateTime(Math.floor(Date.parse(value) / 1000));
  return String(value);
};

// Links (account, deal, contact) are named on the page itself; the history only says
// when one of them was switched.
const isShown = (change, field) =>
  change.changedFields?.[field] &&
  (change.action === 'updated' || !RELATION_FIELDS.includes(field));

const describe = change =>
  FIELD_ORDER.filter(field => isShown(change, field)).map(field => {
    const [before, after] = change.changedFields[field];
    if (RELATION_FIELDS.includes(field))
      return {
        field,
        label: fieldLabel(field),
        text: t('FINANCE.HISTORY.LINK_CHANGED'),
      };
    if (change.action === 'created')
      return {
        field,
        label: fieldLabel(field),
        text: formatValue(field, after),
      };
    if (change.action === 'destroyed')
      return {
        field,
        label: fieldLabel(field),
        text: formatValue(field, before),
      };
    return {
      field,
      label: fieldLabel(field),
      text: `${formatValue(field, before)} → ${formatValue(field, after)}`,
    };
  });

const entries = computed(() =>
  [...changes.value].reverse().map(change => ({
    ...change,
    title: t(`FINANCE.HISTORY.ACTIONS.${change.action.toUpperCase()}`),
    // Without a user the system did it; a user no longer there is not the system.
    who:
      change.user?.name ||
      t(
        change.userId
          ? 'FINANCE.HISTORY.REMOVED_USER'
          : 'FINANCE.HISTORY.SYSTEM'
      ),
    when: formatDealDateTime(change.createdAt),
    lines: describe(change),
  }))
);

watch([() => props.transactionId, () => props.version], load, {
  immediate: true,
});
</script>

<template>
  <section class="mt-6" aria-labelledby="finance-history-title">
    <h3
      id="finance-history-title"
      class="mb-1 text-base font-medium text-n-slate-12"
    >
      {{ t('FINANCE.HISTORY.TITLE') }}
    </h3>
    <p class="mb-3 text-sm text-n-slate-11">
      {{ t('FINANCE.HISTORY.DESCRIPTION') }}
    </p>

    <p v-if="state === 'loading'" class="mb-0 text-sm text-n-slate-11">
      {{ t('FINANCE.HISTORY.LOADING') }}
    </p>
    <div
      v-else-if="state === 'error'"
      class="flex flex-wrap items-center gap-2"
    >
      <p class="mb-0 text-sm text-n-ruby-11" role="alert">
        {{ t('FINANCE.HISTORY.LOAD_ERROR') }}
      </p>
      <Button
        size="sm"
        variant="ghost"
        :label="t('FINANCE.PIX_RECEIPTS.RETRY')"
        @click="load"
      />
    </div>
    <p v-else-if="!entries.length" class="mb-0 text-sm text-n-slate-11">
      {{ t('FINANCE.HISTORY.EMPTY') }}
    </p>
    <ol v-else class="flex flex-col gap-3 p-0 m-0 list-none">
      <li
        v-for="entry in entries"
        :key="entry.id"
        class="py-3 border-t border-n-weak first:border-t-0 first:pt-0"
        data-test="finance-history-entry"
      >
        <p class="flex flex-wrap gap-x-2 mb-1 text-sm text-n-slate-12">
          <span class="font-medium">{{ entry.title }}</span>
          <span class="text-n-slate-11">{{ entry.who }}</span>
          <span class="text-n-slate-11">{{ entry.when }}</span>
        </p>
        <dl
          v-if="entry.lines.length"
          class="grid gap-x-4 gap-y-1 m-0 sm:grid-cols-[10rem_1fr]"
        >
          <template v-for="line in entry.lines" :key="line.field">
            <dt class="text-xs text-n-slate-11">{{ line.label }}</dt>
            <dd class="mb-0 text-sm break-words tabular-nums text-n-slate-12">
              {{ line.text }}
            </dd>
          </template>
        </dl>
        <p v-if="entry.reason" class="mt-1 mb-0 text-sm text-n-slate-12">
          <span class="text-n-slate-11">
            {{ t('FINANCE.HISTORY.REASON') }}:
          </span>
          {{ entry.reason }}
        </p>
      </li>
    </ol>
  </section>
</template>
