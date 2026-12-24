<script setup>
import { interfaceLocale } from 'dashboard/helper/interfaceLocale';
import { onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAccount } from 'dashboard/composables/useAccount';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import { parseAPIErrorResponse } from 'dashboard/store/utils/api';
import Button from 'dashboard/components-next/button/Button.vue';
import CalculationList from './CalculationList.vue';
import { useRunLabels } from '../useRunLabels';

const props = defineProps({
  agent: { type: Object, required: true },
  versions: { type: Array, required: true },
});

const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const store = useAiAgentsStore();
const statuses = [
  'sent',
  'handed_off',
  'skipped',
  'failed',
  'running',
  'suggested',
];
const events = [
  'rewritten',
  'blocked',
  'handed_off',
  'failed',
  'limit',
  'skipped',
  'knowledge_changed',
];
const ratings = [
  'correct',
  'incorrect',
  'incomplete',
  'unnecessary_handoff',
  'appropriate_block',
  'inappropriate_block',
  'naturalness',
  'memory',
];
const days = [7, 30, 90];
const fields = [
  {
    name: 'days',
    label: 'PERIOD',
    values: days.map(value => ({
      value,
      label: t('AI_AGENT.RUNS.DAYS', { days: value }),
    })),
  },
  {
    name: 'inbox_id',
    label: 'CHANNEL',
    values: props.agent.channels?.map(channel => ({
      value: channel.inboxId,
      label: channel.inboxName,
    })),
  },
  {
    name: 'event',
    label: 'EVENT',
    values: events.map(value => ({
      value,
      label: t(`AI_AGENT.RUNS.EVENTS.${value}`),
    })),
  },
  {
    name: 'status',
    label: 'STATUS',
    values: statuses.map(value => ({
      value,
      label: t(`AI_AGENT.RUNS.STATUSES.${value}`),
    })),
  },
];

const filters = ref({
  days: 30,
  inbox_id: '',
  event: '',
  status: '',
  version_id: '',
  provider: '',
});
const rows = ref([]);
const cursor = ref(null);
const busy = ref(false);
const error = ref('');
const selected = ref(null);
const detail = ref(null);
const rating = ref('');
const note = ref('');
let listToken = 0;
let detailToken = 0;

const load = async (before = null) => {
  listToken += 1;
  const token = listToken;
  busy.value = true;
  error.value = '';
  try {
    const { data } = await AiAgentsAPI.runs(props.agent.id, {
      ...filters.value,
      before,
    });
    if (token !== listToken) return;
    rows.value = data.payload;
    cursor.value = data.next_cursor;
    selected.value = null;
    detail.value = null;
  } catch (e) {
    if (token === listToken) error.value = String(parseAPIErrorResponse(e));
  } finally {
    if (token === listToken) busy.value = false;
  }
};

const open = async id => {
  detailToken += 1;
  const token = detailToken;
  selected.value = selected.value === id ? null : id;
  detail.value = null;
  rating.value = '';
  note.value = '';
  if (!selected.value) return;
  try {
    const { data } = await AiAgentsAPI.runDetail(props.agent.id, id);
    if (token === detailToken && selected.value === id)
      detail.value = data.payload;
  } catch (e) {
    if (token === detailToken) error.value = String(parseAPIErrorResponse(e));
  }
};

const review = async () => {
  const id = detail.value.id;
  try {
    const { data } = await AiAgentsAPI.reviewRun(props.agent.id, id, {
      rating: rating.value,
      note: note.value,
    });
    if (detail.value?.id !== id) return;
    detail.value.reviews = [
      data.payload,
      ...detail.value.reviews.filter(item => item.id !== data.payload.id),
    ];
    rating.value = '';
    note.value = '';
  } catch (e) {
    error.value = String(parseAPIErrorResponse(e));
  }
};

const { reasonText, checksText } = useRunLabels();

const timestamp = value => new Date(value).toLocaleString(interfaceLocale());
onMounted(() => load());
</script>

<template>
  <section class="grid min-w-0 gap-3">
    <h2 class="m-0 text-sm font-semibold text-n-slate-12">
      {{ t('AI_AGENT.RUNS.TITLE') }}
    </h2>
    <form
      class="grid gap-2 sm:grid-cols-2 lg:grid-cols-3"
      @submit.prevent="load()"
    >
      <label
        v-for="field in fields"
        :key="field.name"
        class="grid min-w-0 gap-1 text-sm text-n-slate-12"
      >
        {{ t(`AI_AGENT.RUNS.${field.label}`) }}
        <select v-model="filters[field.name]" class="!mb-0">
          <option v-if="field.name !== 'days'" value="">
            {{ t('AI_AGENT.RUNS.ALL') }}
          </option>
          <option
            v-for="item in field.values"
            :key="item.value"
            :value="item.value"
          >
            {{ item.label }}
          </option>
        </select>
      </label>
      <label class="grid gap-1 text-sm text-n-slate-12">
        {{ t('AI_AGENT.RUNS.VERSION') }}
        <select v-model="filters.version_id" class="!mb-0">
          <option value="">{{ t('AI_AGENT.RUNS.ALL') }}</option>
          <option
            v-for="version in versions"
            :key="version.id"
            :value="version.id"
          >
            {{ version.number }}
          </option>
        </select>
      </label>
      <label class="grid gap-1 text-sm text-n-slate-12">
        {{ t('AI_AGENT.CENTRAL.LAB.PROVIDER') }}
        <select v-model="filters.provider" class="!mb-0">
          <option value="">{{ t('AI_AGENT.RUNS.ALL') }}</option>
          <option
            v-for="provider in store.provider.providers"
            :key="provider.id"
            :value="provider.id"
          >
            {{ provider.name }}
          </option>
        </select>
      </label>
      <Button
        class="self-end justify-self-start"
        type="submit"
        sm
        outline
        :label="t('AI_AGENT.RUNS.FILTER')"
      />
    </form>
    <p v-if="error" role="alert" class="m-0 text-sm text-n-ruby-11">
      {{ error }}
    </p>
    <p v-if="busy" role="status" class="m-0 text-sm text-n-slate-11">
      {{ t('AI_AGENT.CENTRAL.LOADING') }}
    </p>
    <p v-else-if="!rows.length" class="m-0 text-sm text-n-slate-11">
      {{ t('AI_AGENT.RUNS.EMPTY') }}
    </p>
    <ul
      v-else
      class="m-0 list-none divide-y divide-n-weak border-y border-n-weak"
    >
      <li v-for="item in rows" :key="item.id" class="min-w-0">
        <button
          class="flex w-full flex-wrap justify-between gap-1 py-3 text-start text-sm text-n-slate-12"
          type="button"
          :aria-expanded="selected === item.id"
          @click="open(item.id)"
        >
          <span
            >{{ t(`AI_AGENT.RUNS.STATUSES.${item.status}`) }} ·
            {{ item.inbox_name || '—' }}</span
          >
          <time class="text-n-slate-11" :datetime="item.created_at">{{
            timestamp(item.created_at)
          }}</time>
        </button>
        <div
          v-if="selected === item.id && detail"
          class="grid min-w-0 gap-3 pb-3 text-sm text-n-slate-11"
        >
          <p v-if="detail.outcome_reason" class="m-0 break-words">
            {{ reasonText(detail.outcome_reason) }}
          </p>
          <p v-if="detail.guard_codes.length" class="m-0 break-words">
            {{
              t('AI_AGENT.RUNS.CHECKED', {
                list: checksText(detail.guard_codes),
              })
            }}
          </p>
          <dl class="m-0 grid grid-cols-[auto_1fr] gap-x-3">
            <dt>{{ t('AI_AGENT.CENTRAL.LAB.PROVIDER') }}</dt>
            <dd>{{ detail.provider || '—' }}</dd>
            <dt>{{ t('AI_AGENT.CENTRAL.LAB.MODEL') }}</dt>
            <dd class="break-words">{{ detail.model || '—' }}</dd>
            <dt>{{ t('AI_AGENT.RUNS.VERSION') }}</dt>
            <dd>{{ detail.version_number || '—' }}</dd>
            <dt>{{ t('AI_AGENT.TEST.DIAG.CALLS') }}</dt>
            <dd>{{ detail.calls_count }}</dd>
            <dt>{{ t('AI_AGENT.TEST.DIAG.TIME') }}</dt>
            <dd>
              {{
                detail.latency_ms == null
                  ? '—'
                  : t('AI_AGENT.TEST.DIAG.SECONDS', {
                      value: (detail.latency_ms / 1000).toFixed(1),
                    })
              }}
            </dd>
            <dt>{{ t('AI_AGENT.TEST.DIAG.TOKENS') }}</dt>
            <dd>
              {{
                t('AI_AGENT.TEST.DIAG.TOKENS_VALUE', {
                  input: detail.input_tokens,
                  output: detail.output_tokens,
                })
              }}
            </dd>
          </dl>
          <p
            v-if="detail.evidence.retrieved_sources?.length"
            class="m-0 break-words"
          >
            {{ t('AI_AGENT.CENTRAL.LAB.RETRIEVED') }} ·
            {{
              detail.evidence.retrieved_sources
                .map(source => source.title)
                .join(', ')
            }}
          </p>
          <p
            v-if="detail.evidence.cited_sources?.length"
            class="m-0 break-words"
          >
            {{ t('AI_AGENT.CENTRAL.LAB.CITED') }} ·
            {{
              detail.evidence.cited_sources
                .map(source => source.title)
                .join(', ')
            }}
          </p>
          <CalculationList
            :calculations="detail.evidence.calculations"
            :lookups="detail.evidence.lookups"
          />
          <RouterLink
            v-if="detail.conversation_id"
            class="w-fit text-n-blue-11 underline"
            :to="
              accountScopedRoute('inbox_conversation', {
                conversation_id: detail.conversation_id,
              })
            "
          >
            {{ t('AI_AGENT.RUNS.CONVERSATION') }}
          </RouterLink>
          <form
            class="grid gap-2 border-t border-n-weak pt-2 sm:grid-cols-2"
            @submit.prevent="review"
          >
            <label class="grid gap-1">
              {{ t('AI_AGENT.RUNS.REVIEW') }}
              <select v-model="rating" required class="!mb-0">
                <option value="">{{ t('AI_AGENT.RUNS.CHOOSE_REVIEW') }}</option>
                <option v-for="value in ratings" :key="value" :value="value">
                  {{ t(`AI_AGENT.RUNS.RATINGS.${value}`) }}
                </option>
              </select>
            </label>
            <label class="grid gap-1">
              {{ t('AI_AGENT.RUNS.NOTE') }}
              <input v-model="note" type="text" maxlength="300" class="!mb-0" />
            </label>
            <Button
              class="justify-self-start"
              type="submit"
              sm
              outline
              :disabled="!rating"
              :label="t('AI_AGENT.RUNS.SAVE_REVIEW')"
            />
          </form>
          <ul v-if="detail.reviews.length" class="m-0 list-none">
            <li
              v-for="feedback in detail.reviews"
              :key="feedback.id"
              class="break-words"
            >
              {{ t(`AI_AGENT.RUNS.RATINGS.${feedback.rating}`) }} ·
              {{ timestamp(feedback.updated_at) }}
              <p v-if="feedback.note" class="m-0">{{ feedback.note }}</p>
            </li>
          </ul>
        </div>
      </li>
    </ul>
    <div class="flex flex-wrap gap-2">
      <Button
        v-if="cursor"
        sm
        slate
        outline
        :label="t('AI_AGENT.RUNS.NEXT')"
        @click="load(cursor)"
      />
      <Button
        v-if="rows.length"
        sm
        slate
        ghost
        :label="t('AI_AGENT.RUNS.FIRST')"
        @click="load()"
      />
    </div>
  </section>
</template>
