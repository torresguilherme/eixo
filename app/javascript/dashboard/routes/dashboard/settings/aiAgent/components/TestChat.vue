<script setup>
import { ref, shallowRef, nextTick, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRunLabels } from '../useRunLabels';
import Button from 'dashboard/components-next/button/Button.vue';
import CalculationList from './CalculationList.vue';

const props = defineProps({
  agentName: { type: String, default: '' },
  canTest: { type: Boolean, default: false },
  runPreview: { type: Function, required: true },
  // Changing it (the settings changed) restarts the conversation.
  resetKey: { type: String, default: '' },
});

const emit = defineEmits(['restart']);
const { t } = useI18n();
const { reasonText, checksText } = useRunLabels();
const messages = ref([]);
const draft = ref('');
const thinking = ref(false);
const error = ref('');
const list = ref(null);
const form = ref(null);
const input = ref(null);
const restartButton = ref(null);
// What the agent learned in this test conversation, sent back each turn.
const memory = shallowRef(null);
const openDetails = ref(null);
const closed = ref(false);
const HISTORY_LIMIT = 30;
const MAX_VISIBLE_MESSAGES = 60;
let generation = 0;

const suggestions = [
  'AI_AGENT.TEST.SUGGESTION_1',
  'AI_AGENT.TEST.SUGGESTION_2',
  'AI_AGENT.TEST.SUGGESTION_3',
];

const scrollDown = async () => {
  await nextTick();
  if (list.value) list.value.scrollTop = list.value.scrollHeight;
};

const queue = () => {
  const content = draft.value.trim();
  if (!content || thinking.value || closed.value || !props.canTest) return;
  messages.value = [...messages.value, { role: 'user', content }].slice(
    -MAX_VISIBLE_MESSAGES
  );
  draft.value = '';
  scrollDown();
};

const send = async text => {
  const content = (text ?? draft.value).trim();
  if (!content || thinking.value || !props.canTest || closed.value) return;
  const focusedHere =
    form.value?.contains(document.activeElement) ||
    list.value?.contains(document.activeElement);
  const currentGeneration = generation;
  draft.value = '';
  error.value = '';
  messages.value.push({ role: 'user', content });
  thinking.value = true;
  scrollDown();
  try {
    const result = await props.runPreview(
      messages.value.slice(-HISTORY_LIMIT).map(({ role, content: body }) => ({
        role,
        content: body,
      })),
      memory.value
    );
    if (currentGeneration !== generation) return;
    memory.value = result.memory || null;
    closed.value = result.handoff === true;
    messages.value.push({
      role: 'assistant',
      content: result.reply,
      handoff: result.handoff,
      reason: result.handoffReason,
      diagnostics: result.diagnostics || null,
    });
    messages.value = messages.value.slice(-MAX_VISIBLE_MESSAGES);
  } catch (e) {
    if (currentGeneration !== generation) return;
    error.value = e.message || t('AI_AGENT.TEST.ERROR');
    messages.value.pop();
    draft.value = content;
  } finally {
    if (currentGeneration === generation) {
      thinking.value = false;
      await scrollDown();
      if (focusedHere && document.activeElement === document.body) {
        if (closed.value) restartButton.value?.$el.focus();
        else input.value?.focus();
      }
    }
  }
};

const restart = () => {
  generation += 1;
  thinking.value = false;
  draft.value = '';
  emit('restart');
  messages.value = [];
  memory.value = null;
  closed.value = false;
  openDetails.value = null;
  error.value = '';
};

const toggleDetails = index => {
  openDetails.value = openDetails.value === index ? null : index;
};

const sourceList = sources =>
  (sources || []).map(source =>
    [source.title, source.code, ...Object.values(source.origin?.location || {})]
      .filter(Boolean)
      .join(' · ')
  );

const seconds = ms => (Number(ms || 0) / 1000).toFixed(1);

watch(() => props.resetKey, restart);
</script>

<template>
  <section
    class="flex flex-col overflow-hidden rounded-lg outline outline-1 outline-n-weak bg-n-solid-1 h-[34rem]"
  >
    <header
      class="flex items-center justify-between gap-2 px-4 py-3 border-b border-n-weak"
    >
      <div class="flex items-center gap-2 min-w-0">
        <span
          class="flex items-center justify-center rounded-full size-8 bg-n-teal-9 text-white"
        >
          <span class="i-lucide-headset size-4" />
        </span>
        <div class="min-w-0">
          <p class="text-sm font-semibold truncate text-n-slate-12">
            {{ agentName || t('AI_AGENT.DEFAULTS.NAME') }}
          </p>
          <p class="text-xs text-n-slate-11">
            {{ t('AI_AGENT.TEST.SUBTITLE') }}
          </p>
        </div>
      </div>
      <Button
        v-if="messages.length"
        ref="restartButton"
        class="shrink-0"
        xs
        ghost
        slate
        icon="i-lucide-rotate-ccw"
        :label="t('AI_AGENT.TEST.RESTART')"
        @click="restart"
      />
    </header>

    <div
      ref="list"
      role="log"
      :aria-label="t('AI_AGENT.TEST.SUBTITLE')"
      tabindex="0"
      class="flex flex-col flex-1 gap-2 p-4 overflow-y-auto bg-n-alpha-1"
    >
      <div
        v-if="!messages.length"
        class="flex flex-col items-center justify-center flex-1 gap-3 text-center"
      >
        <span class="i-lucide-messages-square size-8 text-n-slate-9" />
        <p class="text-sm text-n-slate-11 max-w-[18rem]">
          {{
            canTest ? t('AI_AGENT.TEST.EMPTY') : t('AI_AGENT.TEST.NEEDS_KEY')
          }}
        </p>
        <div v-if="canTest" class="flex flex-wrap justify-center gap-2">
          <button
            v-for="key in suggestions"
            :key="key"
            type="button"
            class="px-3 py-1 text-xs rounded-full bg-n-solid-1 outline outline-1 outline-n-weak text-n-slate-12 hover:bg-n-alpha-2"
            @click="send(t(key))"
          >
            {{ t(key) }}
          </button>
        </div>
      </div>
      <template v-for="(message, index) in messages" :key="index">
        <div
          class="max-w-[85%] px-3 py-2 text-sm rounded-lg whitespace-pre-wrap break-words"
          :class="
            message.role === 'user'
              ? 'self-end bg-n-solid-blue text-n-slate-12'
              : 'self-start bg-n-solid-1 text-n-slate-12 outline outline-1 outline-n-weak'
          "
        >
          {{ message.content }}
        </div>
        <p
          v-if="message.handoff"
          class="self-start flex items-center gap-1 px-2 text-xs text-n-amber-11"
        >
          <span class="i-lucide-user-round-check size-3.5" />
          {{
            t('AI_AGENT.TEST.HANDOFF', {
              reason: message.reason ? reasonText(message.reason) : '-',
            })
          }}
        </p>
        <div v-if="message.diagnostics" class="self-start px-1">
          <button
            type="button"
            class="text-xs text-n-slate-11 hover:text-n-slate-12"
            :aria-expanded="openDetails === index"
            @click="toggleDetails(index)"
          >
            {{ t('AI_AGENT.TEST.DETAILS') }}
          </button>
          <dl
            v-if="openDetails === index"
            class="grid grid-cols-[auto_1fr] gap-x-3 gap-y-0.5 mt-1 text-xs text-n-slate-11"
          >
            <dt>{{ t('AI_AGENT.TEST.DIAG.CALLS') }}</dt>
            <dd class="tabular-nums">
              {{
                message.diagnostics.regenerations
                  ? t('AI_AGENT.TEST.DIAG.CALLS_REWRITTEN', {
                      calls: message.diagnostics.calls,
                      count: message.diagnostics.regenerations,
                    })
                  : message.diagnostics.calls
              }}
            </dd>
            <template v-if="message.diagnostics.simulated">
              <dt>{{ t('AI_AGENT.CENTRAL.LAB.VERSION') }}</dt>
              <dd>{{ message.diagnostics.versionNumber }}</dd>
              <dt>{{ t('AI_AGENT.CENTRAL.LAB.MODEL') }}</dt>
              <dd>{{ message.diagnostics.model }}</dd>
              <dt>{{ t('AI_AGENT.CENTRAL.LAB.PROVIDER') }}</dt>
              <dd>{{ message.diagnostics.provider }}</dd>
              <dt>{{ t('AI_AGENT.CENTRAL.LAB.RETRIES') }}</dt>
              <dd>{{ message.diagnostics.retries }}</dd>
              <dt>{{ t('AI_AGENT.CENTRAL.LAB.EMOJI_MODE') }}</dt>
              <dd>{{ message.diagnostics.emojiMode }}</dd>
              <dt v-if="message.diagnostics.rules?.length">
                {{ t('AI_AGENT.CENTRAL.LAB.RULES') }}
              </dt>
              <dd v-if="message.diagnostics.rules?.length">
                {{ message.diagnostics.rules.join(', ') }}
              </dd>
              <dt v-if="message.diagnostics.memoryKeys?.length">
                {{ t('AI_AGENT.CENTRAL.LAB.MEMORY') }}
              </dt>
              <dd v-if="message.diagnostics.memoryKeys?.length">
                {{ message.diagnostics.memoryKeys.join(', ') }}
              </dd>
              <dt>{{ t('AI_AGENT.CENTRAL.LAB.RETRIEVED') }}</dt>
              <dd class="break-words">
                {{
                  sourceList(message.diagnostics.retrievedSources).join(', ') ||
                  '—'
                }}
              </dd>
              <dt>{{ t('AI_AGENT.CENTRAL.LAB.CITED') }}</dt>
              <dd class="break-words">
                {{
                  sourceList(message.diagnostics.citedSources).join(', ') || '—'
                }}
              </dd>
            </template>
            <template v-else>
              <dt>{{ t('AI_AGENT.TEST.DIAG.TIME') }}</dt>
              <dd class="tabular-nums">
                {{
                  t('AI_AGENT.TEST.DIAG.SECONDS', {
                    value: seconds(message.diagnostics.latencyMs),
                  })
                }}
              </dd>
              <dt>{{ t('AI_AGENT.TEST.DIAG.TOKENS') }}</dt>
              <dd class="tabular-nums">
                {{
                  t('AI_AGENT.TEST.DIAG.TOKENS_VALUE', {
                    input: message.diagnostics.inputTokens,
                    output: message.diagnostics.outputTokens,
                  })
                }}
              </dd>
            </template>
            <template v-if="message.diagnostics.sources?.length">
              <dt>{{ t('AI_AGENT.TEST.DIAG.SOURCES') }}</dt>
              <dd>{{ message.diagnostics.sources.join(', ') }}</dd>
            </template>
            <template v-if="message.diagnostics.changedFacts?.length">
              <dt>{{ t('AI_AGENT.TEST.DIAG.LEARNED') }}</dt>
              <dd>{{ message.diagnostics.changedFacts.join(', ') }}</dd>
            </template>
            <template v-if="message.diagnostics.codes?.length">
              <dt>{{ t('AI_AGENT.TEST.DIAG.BLOCKED') }}</dt>
              <dd>{{ checksText(message.diagnostics.codes) }}</dd>
            </template>
          </dl>
          <CalculationList
            v-if="openDetails === index"
            class="mt-2"
            :calculations="message.diagnostics.calculations"
            :lookups="message.diagnostics.lookups"
          />
        </div>
      </template>
      <div
        v-if="thinking"
        class="self-start px-3 py-2 text-sm rounded-lg bg-n-solid-1 text-n-slate-11 outline outline-1 outline-n-weak"
      >
        {{ t('AI_AGENT.TEST.THINKING') }}
      </div>
    </div>

    <p v-if="error" role="alert" class="px-4 pt-2 text-xs text-n-ruby-11">
      {{ error }}
    </p>
    <form
      ref="form"
      class="flex flex-wrap items-center gap-2 border-t border-n-weak p-3"
      @submit.prevent="send()"
    >
      <input
        ref="input"
        v-model="draft"
        type="text"
        class="min-w-0 flex-1 !mb-0 text-sm"
        maxlength="1500"
        :aria-label="t('AI_AGENT.TEST.PLACEHOLDER')"
        :disabled="!canTest || thinking || closed"
        :placeholder="t('AI_AGENT.TEST.PLACEHOLDER')"
      />
      <Button
        type="button"
        xs
        outline
        :disabled="!canTest || thinking || closed || !draft.trim()"
        :label="t('AI_AGENT.CENTRAL.LAB.QUEUE')"
        @click="queue"
      />
      <Button
        type="submit"
        icon="i-lucide-send-horizontal"
        :aria-label="t('AI_AGENT.CENTRAL.LAB.SEND')"
        :disabled="!canTest || thinking || closed || !draft.trim()"
      />
    </form>
  </section>
</template>
