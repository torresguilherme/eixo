<script setup>
import { interfaceLocale } from 'dashboard/helper/interfaceLocale';
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAccount } from 'dashboard/composables/useAccount';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import { parseAPIErrorResponse } from 'dashboard/store/utils/api';
import Button from 'dashboard/components-next/button/Button.vue';

const props = defineProps({ agentId: { type: Number, required: true } });
const emit = defineEmits(['changed']);
const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const rows = ref([]);
const cursor = ref(null);
const error = ref('');
const busy = ref(false);
const selected = ref(null);
const question = ref('');
const answer = ref('');
const saved = ref(false);
const panel = ref(null);

const request = async task => {
  if (busy.value) return;
  busy.value = true;
  error.value = '';
  try {
    await task();
  } catch (e) {
    error.value = String(parseAPIErrorResponse(e));
  } finally {
    busy.value = false;
  }
};

const load = before =>
  request(async () => {
    const { data } = await AiAgentsAPI.gaps(props.agentId, { before });
    rows.value = data.payload;
    cursor.value = data.next_cursor;
    selected.value = null;
  });

const open = id =>
  request(async () => {
    const { data } = await AiAgentsAPI.gapDetail(props.agentId, id);
    selected.value = data.payload;
    question.value = selected.value.faq_question || '';
    answer.value = '';
    saved.value = false;
  });

const save = () =>
  request(async () => {
    const { data } = await AiAgentsAPI.draftGap(
      props.agentId,
      selected.value.id,
      { question: question.value, answer: answer.value }
    );
    rows.value = rows.value.map(row =>
      row.id === data.payload.id ? data.payload : row
    );
    saved.value = true;
    emit('changed');
  });

const refresh = () => {
  if (panel.value?.open) load();
};

defineExpose({ refresh });
</script>

<template>
  <details
    ref="panel"
    class="border-y border-n-weak py-3"
    @toggle="event => event.target.open && load()"
  >
    <summary class="cursor-pointer text-sm font-medium text-n-slate-12">
      {{ t('AI_AGENT.GAPS.TITLE') }}
    </summary>
    <div class="mt-3 grid gap-3">
      <p v-if="error" role="alert" class="m-0 text-sm text-n-ruby-11">
        {{ error }}
      </p>
      <p v-if="busy" role="status" class="m-0 text-sm text-n-slate-11">
        {{ t('AI_AGENT.CENTRAL.LOADING') }}
      </p>
      <p v-else-if="!rows.length" class="m-0 text-sm text-n-slate-11">
        {{ t('AI_AGENT.GAPS.EMPTY') }}
      </p>
      <ul v-else class="m-0 list-none divide-y divide-n-weak">
        <li v-for="row in rows" :key="row.id">
          <button
            type="button"
            class="flex w-full flex-wrap justify-between gap-1 py-2 text-start text-sm"
            @click="open(row.id)"
          >
            <span class="text-n-slate-12"
              >{{ t(`AI_AGENT.GAPS.REASONS.${row.reason}`) }}
              {{ row.product_name }}</span
            >
            <span class="text-n-slate-11"
              >{{ t('AI_AGENT.GAPS.COUNT', { count: row.occurrences }) }} ·
              {{ t(`AI_AGENT.GAPS.STATES.${row.status}`) }}</span
            >
          </button>
          <p class="m-0 pb-2 text-xs text-n-slate-11">
            {{
              new Date(row.last_occurred_at).toLocaleString(interfaceLocale())
            }}
          </p>
          <form
            v-if="selected?.id === row.id"
            class="grid gap-2 pb-3"
            @submit.prevent="save"
          >
            <ul v-if="selected.examples.length" class="m-0 list-none text-sm">
              <li v-for="item in selected.examples" :key="item.id">
                <RouterLink
                  class="text-n-blue-11 underline"
                  :to="
                    accountScopedRoute('inbox_conversation', {
                      conversation_id: item.conversation_id,
                    })
                  "
                >
                  {{ t('AI_AGENT.RUNS.CONVERSATION') }} #{{
                    item.conversation_id
                  }}
                </RouterLink>
              </li>
            </ul>
            <label class="grid gap-1 text-sm text-n-slate-12">
              {{ t('AI_AGENT.GAPS.QUESTION') }}
              <input
                v-model="question"
                type="text"
                required
                maxlength="300"
                class="!mb-0"
              />
            </label>
            <label class="grid gap-1 text-sm text-n-slate-12">
              {{ t('AI_AGENT.GAPS.ANSWER') }}
              <textarea
                v-model="answer"
                required
                maxlength="1500"
                rows="3"
                class="!mb-0"
              />
            </label>
            <Button
              class="justify-self-start"
              type="submit"
              sm
              :disabled="busy"
              :label="t('AI_AGENT.GAPS.SAVE')"
            />
            <p v-if="saved" role="status" class="m-0 text-sm text-n-slate-11">
              {{ t('AI_AGENT.GAPS.SAVED') }}
            </p>
          </form>
        </li>
      </ul>
      <Button
        v-if="cursor"
        class="justify-self-start"
        sm
        slate
        outline
        :label="t('AI_AGENT.RUNS.NEXT')"
        @click="load(cursor)"
      />
    </div>
  </details>
</template>
