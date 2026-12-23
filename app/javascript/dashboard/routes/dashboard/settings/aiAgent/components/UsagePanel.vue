<script setup>
import { interfaceLocale } from 'dashboard/helper/interfaceLocale';
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import Button from 'dashboard/components-next/button/Button.vue';
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import { parseRate } from 'dashboard/helper/money';
import { parseAPIErrorResponse } from 'dashboard/store/utils/api';

const props = defineProps({
  agentId: { type: Number, required: true },
  inboxes: { type: Array, required: true },
});

const { t } = useI18n();
const store = useAiAgentsStore();
const { run, isPending } = useAbortableRequest();
const filters = ref({
  days: 30,
  agent_id: props.agentId,
  inbox_id: '',
  type: '',
  provider: '',
  model: '',
});
const data = ref(null);
const appliedAgentId = ref(null);
const error = ref('');
const saved = ref('');
const scope = ref('account');
const budget = ref({});
const price = ref({
  provider: '',
  model: '',
  currency: 'USD',
  effective_on: new Date().toISOString().slice(0, 10),
  input_price: '',
  output_price: '',
  cached_input_price: '',
});
const saving = ref(false);
const current = computed(() => data.value?.[scope.value]);
const budgetFields = {
  calls: 'MAX_CALLS',
  tokens: 'MAX_TOKENS',
};
const RATES = ['input_price', 'output_price', 'cached_input_price'];
const CURRENCIES = ['BRL', 'USD', 'EUR'];
const currencies = computed(() => [
  ...new Set([...CURRENCIES, budget.value.currency].filter(Boolean)),
]);
const priceFields = {
  provider: 'AI_AGENT.USAGE.PROVIDER',
  model: 'AI_AGENT.USAGE.MODEL',
  currency: 'AI_AGENT.USAGE.CURRENCY',
  effective_on: 'AI_AGENT.USAGE.EFFECTIVE',
  input_price: 'AI_AGENT.USAGE.INPUT_PRICE',
  output_price: 'AI_AGENT.USAGE.OUTPUT_PRICE',
  cached_input_price: 'AI_AGENT.USAGE.CACHED_PRICE',
};
const types = {
  automatic: 'AUTOMATIC',
  suggestion: 'SUGGESTION',
  laboratory: 'LABORATORY',
};
const columns = [
  'TYPE',
  'MODEL',
  'CALLS',
  'INPUT',
  'OUTPUT',
  'CACHED',
  'RETRIES',
  'REWRITES',
  'LATENCY',
  'FAILURES',
  'COST',
];
const nearLimit = computed(() => {
  const currentData = current.value;
  if (!currentData) return false;
  const { limits, committed_and_reserved: usage } = currentData;
  return [
    [usage.calls, limits.calls],
    [usage.tokens, limits.tokens],
    [usage.amounts?.[limits.currency], limits.amount],
  ].some(([used, limit]) => limit && Number(used) / Number(limit) >= 0.8);
});
const number = value =>
  new Intl.NumberFormat(interfaceLocale()).format(value || 0);
// A calendar day of the server ("2027-01-01"), read without moving it to another time zone.
const day = value =>
  new Date(`${value}T00:00:00Z`).toLocaleDateString(interfaceLocale(), {
    timeZone: 'UTC',
  });
const cost = row =>
  row.estimated_currency && Number(row.priced_runs) === Number(row.runs)
    ? new Intl.NumberFormat(interfaceLocale(), {
        style: 'currency',
        currency: row.estimated_currency,
        maximumFractionDigits: 8,
      }).format(row.estimated_cost)
    : t('AI_AGENT.USAGE.UNAVAILABLE');

const load = async () => {
  error.value = '';
  const requested = { ...filters.value };
  try {
    const response = await run(signal =>
      AiAgentsAPI.usage(requested, { signal })
    );
    if (response) {
      appliedAgentId.value = requested.agent_id;
      data.value = response.data;
    }
  } catch {
    error.value = t('AI_AGENT.USAGE.ERROR');
  }
};

watch(
  () => filters.value.agent_id,
  () => {
    scope.value = 'account';
  }
);
watch(current, value => {
  const limits = value?.limits;
  budget.value = { ...limits, currency: limits?.currency || 'USD' };
});
const save = async task => {
  saving.value = true;
  error.value = '';
  saved.value = '';
  try {
    await task();
    await load();
    saved.value = t('AI_AGENT.USAGE.SAVED');
  } catch (e) {
    error.value = e.response
      ? String(parseAPIErrorResponse(e))
      : t('AI_AGENT.USAGE.ERROR');
  } finally {
    saving.value = false;
  }
};
const saveBudget = () =>
  save(() =>
    AiAgentsAPI.saveBudget(
      scope.value === 'agent' ? appliedAgentId.value : null,
      {
        calls: budget.value.calls ? Number(budget.value.calls) : null,
        tokens: budget.value.tokens ? Number(budget.value.tokens) : null,
        amount: budget.value.amount ? String(budget.value.amount) : null,
        currency: budget.value.amount ? budget.value.currency : null,
      }
    )
  );
const savePrice = () => {
  const filled = RATES.filter(key => price.value[key]);
  const rates = Object.fromEntries(
    filled.map(key => [key, parseRate(price.value[key])])
  );
  saved.value = '';
  if (Object.values(rates).includes(null)) {
    error.value = t('AI_AGENT.USAGE.RATE_INVALID');
    return undefined;
  }
  return save(() =>
    AiAgentsAPI.saveUsagePrice({
      ...price.value,
      cached_input_price: null,
      ...rates,
    })
  );
};
onMounted(load);
</script>

<template>
  <section
    class="flex min-w-0 flex-col gap-3 border-t border-n-weak pt-4 text-sm"
  >
    <header>
      <h2 class="m-0 text-base font-medium">{{ t('AI_AGENT.USAGE.TITLE') }}</h2>
      <p class="m-0 text-n-slate-11">{{ t('AI_AGENT.USAGE.HELP') }}</p>
    </header>
    <form
      class="grid gap-2 sm:grid-cols-2 lg:grid-cols-3"
      @submit.prevent="load"
    >
      <label>
        {{ t('AI_AGENT.RUNS.PERIOD') }}
        <select v-model="filters.days" class="!mb-0">
          <option v-for="days in [7, 30, 90]" :key="days" :value="days">
            {{ t('AI_AGENT.USAGE.DAYS', { days }) }}
          </option>
        </select>
      </label>
      <label>
        {{ t('AI_AGENT.USAGE.AGENT') }}
        <select v-model="filters.agent_id" class="!mb-0">
          <option value="">{{ t('AI_AGENT.RUNS.ALL') }}</option>
          <option
            v-for="agent in store.getAgents"
            :key="agent.id"
            :value="agent.id"
          >
            {{ agent.name }}
          </option>
        </select>
      </label>
      <label>
        {{ t('AI_AGENT.RUNS.CHANNEL') }}
        <select v-model="filters.inbox_id" class="!mb-0">
          <option value="">{{ t('AI_AGENT.RUNS.ALL') }}</option>
          <option v-for="inbox in inboxes" :key="inbox.id" :value="inbox.id">
            {{ inbox.name }}
          </option>
        </select>
      </label>
      <label>
        {{ t('AI_AGENT.USAGE.TYPE') }}
        <select v-model="filters.type" class="!mb-0">
          <option value="">{{ t('AI_AGENT.RUNS.ALL') }}</option>
          <option v-for="(label, key) in types" :key="key" :value="key">
            {{ t(`AI_AGENT.USAGE.${label}`) }}
          </option>
        </select>
      </label>
      <label>
        {{ t('AI_AGENT.USAGE.PROVIDER') }}
        <input
          v-model.trim="filters.provider"
          type="text"
          maxlength="150"
          class="!mb-0"
        />
      </label>
      <label>
        {{ t('AI_AGENT.USAGE.MODEL') }}
        <input
          v-model.trim="filters.model"
          type="text"
          maxlength="150"
          class="!mb-0"
        />
      </label>
      <Button
        :label="t('AI_AGENT.RUNS.FILTER')"
        outline
        slate
        sm
        type="submit"
        :is-loading="isPending"
        class="justify-self-start"
      />
    </form>
    <p v-if="error" role="alert" class="m-0 text-n-ruby-11">{{ error }}</p>
    <p v-if="saved" role="status" class="m-0 text-n-teal-11">{{ saved }}</p>
    <p v-if="isPending" role="status" class="m-0 text-n-slate-11">
      {{ t('AI_AGENT.CENTRAL.LOADING') }}
    </p>
    <div
      v-if="data?.rows.length"
      class="overflow-x-auto"
      tabindex="0"
      role="region"
      :aria-label="t('AI_AGENT.USAGE.TITLE')"
    >
      <table class="w-full text-start">
        <caption class="sr-only">
          {{
            t('AI_AGENT.USAGE.TITLE')
          }}
        </caption>
        <thead>
          <tr class="border-b border-n-weak text-n-slate-11">
            <th
              v-for="column in columns"
              :key="column"
              scope="col"
              class="px-2 py-2 text-start font-medium"
            >
              {{ t(`AI_AGENT.USAGE.${column}`) }}
            </th>
          </tr>
        </thead>
        <tbody class="divide-y divide-n-weak">
          <tr v-for="(row, i) in data.rows" :key="i">
            <td class="px-2 py-2">
              {{
                t(
                  `AI_AGENT.USAGE.${types[row.sandbox ? 'laboratory' : row.suggestion ? 'suggestion' : 'automatic']}`
                )
              }}
            </td>
            <td class="px-2 py-2">
              {{
                [row.provider, row.model].filter(Boolean).join(' / ') ||
                t('AI_AGENT.USAGE.UNAVAILABLE')
              }}
            </td>
            <td class="px-2 py-2">{{ number(row.calls_count) }}</td>
            <td class="px-2 py-2">{{ number(row.input_tokens) }}</td>
            <td class="px-2 py-2">{{ number(row.output_tokens) }}</td>
            <td class="px-2 py-2">
              {{
                row.cached_input_tokens == null
                  ? t('AI_AGENT.USAGE.UNAVAILABLE')
                  : number(row.cached_input_tokens)
              }}
            </td>
            <td class="px-2 py-2">
              {{
                number(
                  Math.max(
                    0,
                    row.attempts - row.regenerations - row.started_runs
                  )
                )
              }}
            </td>
            <td class="px-2 py-2">{{ number(row.regenerations) }}</td>
            <td class="px-2 py-2">
              {{
                row.average_latency_ms == null
                  ? t('AI_AGENT.USAGE.UNAVAILABLE')
                  : t('AI_AGENT.USAGE.MILLISECONDS', {
                      value: number(Math.round(row.average_latency_ms)),
                    })
              }}
            </td>
            <td class="px-2 py-2">{{ number(row.failures) }}</td>
            <td class="px-2 py-2">{{ cost(row) }}</td>
          </tr>
        </tbody>
      </table>
      <p
        v-if="data.rows.some(row => Number(row.incomplete_runs))"
        class="mt-1 text-n-slate-11"
      >
        {{ t('AI_AGENT.USAGE.INCOMPLETE') }}
      </p>
    </div>
    <p v-else-if="data && !isPending" class="m-0 text-n-slate-11">
      {{ t('AI_AGENT.USAGE.EMPTY') }}
    </p>
    <details v-if="data" class="border-t border-n-weak py-2">
      <summary class="cursor-pointer font-medium">
        {{ t('AI_AGENT.USAGE.LIMITS') }}
      </summary>
      <p class="my-2 text-n-slate-11">{{ t('AI_AGENT.USAGE.LIMITS_HELP') }}</p>
      <form class="grid gap-2 sm:grid-cols-2" @submit.prevent="saveBudget">
        <label>
          {{ t('AI_AGENT.USAGE.SCOPE') }}
          <select v-model="scope" class="!mb-0">
            <option value="account">{{ t('AI_AGENT.USAGE.ACCOUNT') }}</option>
            <option
              value="agent"
              :disabled="!data.agent || filters.agent_id !== appliedAgentId"
            >
              {{ t('AI_AGENT.USAGE.AGENT') }}
            </option>
          </select>
        </label>
        <span v-if="current" class="self-end text-n-slate-11">{{
          t('AI_AGENT.USAGE.RENEWS', { date: day(current.renews_on) })
        }}</span>
        <label v-for="(label, key) in budgetFields" :key="key">
          {{ t(`AI_AGENT.USAGE.${label}`) }}
          <input
            v-model="budget[key]"
            type="number"
            min="1"
            step="1"
            class="!mb-0"
          />
        </label>
        <MoneyInput
          v-model="budget.amount"
          :currency="budget.currency || 'USD'"
          :label="t('AI_AGENT.USAGE.MAX_AMOUNT')"
        />
        <label>
          {{ t('AI_AGENT.USAGE.CURRENCY') }}
          <select v-model="budget.currency" class="!mb-0">
            <option v-for="code in currencies" :key="code" :value="code">
              {{ code }}
            </option>
          </select>
        </label>
        <p
          v-if="current?.limit_reason || nearLimit"
          role="status"
          class="m-0 text-n-amber-11 sm:col-span-2"
        >
          {{
            t(
              current?.limit_reason === 'monthly_price_unknown'
                ? 'AI_AGENT.USAGE.PRICE_REQUIRED'
                : current?.limit_reason
                  ? 'AI_AGENT.USAGE.LIMIT_HIT'
                  : 'AI_AGENT.USAGE.NEAR_LIMIT'
            )
          }}
        </p>
        <Button
          :label="t('AI_AGENT.USAGE.SAVE_LIMITS')"
          sm
          type="submit"
          :is-loading="saving"
          class="justify-self-start"
        />
      </form>
    </details>
    <details class="border-t border-n-weak py-2">
      <summary class="cursor-pointer font-medium">
        {{ t('AI_AGENT.USAGE.PRICES') }}
      </summary>
      <form class="mt-2 grid gap-2 sm:grid-cols-2" @submit.prevent="savePrice">
        <label v-for="(label, key) in priceFields" :key="key">
          {{ t(label) }}
          <select
            v-if="key === 'currency'"
            v-model="price.currency"
            class="!mb-0"
          >
            <option v-for="code in CURRENCIES" :key="code" :value="code">
              {{ code }}
            </option>
          </select>
          <input
            v-else
            v-model.trim="price[key]"
            :type="key === 'effective_on' ? 'date' : 'text'"
            :required="key !== 'cached_input_price'"
            class="!mb-0"
          />
        </label>
        <Button
          :label="t('AI_AGENT.USAGE.SAVE_PRICE')"
          sm
          type="submit"
          :is-loading="saving"
          class="self-end justify-self-start"
        />
      </form>
      <ul
        v-if="data?.prices.length"
        class="mt-2 space-y-1 ps-4 text-n-slate-11"
      >
        <li v-for="entry in data.prices" :key="entry.id">
          {{ entry.provider }} / {{ entry.model }} · {{ entry.currency }} ·
          {{ day(entry.effective_on) }}
        </li>
      </ul>
    </details>
  </section>
</template>
