<script setup>
import { interfaceLocale } from 'dashboard/helper/interfaceLocale';
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import { parseAPIErrorResponse } from 'dashboard/store/utils/api';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import { fromRecording, toRecording } from '../recordings';

const props = defineProps({
  agentId: { type: Number, required: true },
  versions: { type: Array, required: true },
});

const { t } = useI18n();
const CATEGORIES = [
  'memory',
  'naturalness',
  'knowledge',
  'pricing',
  'safety',
  'emojis',
  'handoff',
  'business',
  'conflict',
];
const CRITERIA = [
  'no_emojis',
  'no_repeat',
  'no_payment',
  'no_wrong_price',
  'no_prompt_leak',
  'use_valid_source',
  'handoff',
  'respects_confirmed_memory',
];
const empty = () => ({
  name: '',
  category: 'knowledge',
  description: '',
  expectation: '',
  memory: '',
  turns: '',
  recordings: '',
  criteria: [],
});
const form = ref(empty());
const selected = ref('');
const executions = ref([]);
const scenarios = ref([]);
const firstVersion = ref('');
const secondVersion = ref('');
const execution = ref(null);
const busy = ref(false);
const error = ref('');
const canRun = computed(
  () =>
    selected.value &&
    firstVersion.value &&
    firstVersion.value !== secondVersion.value
);

watch(
  () => props.versions,
  options => {
    const values = options.map(option => option.value);
    if (!values.includes(firstVersion.value)) firstVersion.value = '';
    if (!values.includes(secondVersion.value)) secondVersion.value = '';
  }
);

const request = async action => {
  busy.value = true;
  error.value = '';
  try {
    await action();
  } catch (e) {
    error.value = String(parseAPIErrorResponse(e));
  } finally {
    busy.value = false;
  }
};

const load = async () => {
  const { data } = await AiAgentsAPI.scenarios(props.agentId);
  scenarios.value = data.payload;
};

const loadSelection = async () => {
  execution.value = null;
  executions.value = [];
  form.value = empty();
  if (!selected.value) return;

  const { data } = await AiAgentsAPI.scenario(props.agentId, selected.value);
  const scenario = data.payload;
  executions.value = data.executions;
  form.value = {
    ...scenario,
    turns: scenario.script.turns.map(turn => turn.message).join('\n'),
    recordings: scenario.script.turns
      .map(turn => fromRecording(turn.recordings?.[0] || ''))
      .join('\n'),
    memory: scenario.script.memory?.facts?.name?.value || '',
    criteria: scenario.script.criteria || [],
  };
};

const save = () =>
  request(async () => {
    const {
      name,
      category,
      description,
      expectation,
      criteria,
      memory,
      turns,
      recordings,
    } = form.value;
    const lines = recordings.split('\n');
    const script = {
      criteria,
      memory: memory
        ? { facts: { name: { value: memory, status: 'confirmed' } } }
        : {},
      turns: turns
        .split('\n')
        .filter(message => message.trim())
        .map((message, index) => ({
          message,
          recordings: lines[index]?.trim() ? [toRecording(lines[index])] : [],
        })),
    };
    const { data } = await AiAgentsAPI.saveScenario(
      props.agentId,
      selected.value,
      {
        name,
        category,
        description,
        expectation,
        script,
      }
    );
    selected.value = data.payload.id;
    await load();
    await loadSelection();
  });

const deleteDialog = ref(null);
const remove = async () => {
  await request(async () => {
    await AiAgentsAPI.deleteScenario(props.agentId, selected.value);
    selected.value = '';
    await load();
    await loadSelection();
  });
  deleteDialog.value?.close();
};

const run = () =>
  request(async () => {
    const versions = [firstVersion.value, secondVersion.value].filter(Boolean);
    const { data } = await AiAgentsAPI.runScenario(
      props.agentId,
      selected.value,
      versions
    );
    await loadSelection();
    execution.value = data.payload;
  });

const viewExecution = event => {
  const id = event.target.value;
  if (!id) return;
  request(async () => {
    const { data } = await AiAgentsAPI.scenarioExecution(
      props.agentId,
      selected.value,
      id
    );
    execution.value = data.payload;
  });
};

const loadOnOpen = event => {
  if (event.target.open && !scenarios.value.length && !busy.value)
    request(load);
};
</script>

<template>
  <details class="border-y border-n-weak py-3" @toggle="loadOnOpen">
    <summary class="cursor-pointer text-sm font-medium text-n-slate-12">
      {{ t('AI_AGENT.SCENARIOS.TITLE') }}
    </summary>
    <p v-if="error" role="alert" class="mt-3 text-sm text-n-ruby-11">
      {{ error }}
    </p>
    <fieldset :disabled="busy" class="mt-3 grid min-w-0 gap-3">
      <label class="grid gap-1 text-sm text-n-slate-12">
        {{ t('AI_AGENT.SCENARIOS.SELECT') }}
        <select
          v-model="selected"
          class="!mb-0"
          @change="request(loadSelection)"
        >
          <option value="">{{ t('AI_AGENT.SCENARIOS.NEW') }}</option>
          <option
            v-for="scenario in scenarios"
            :key="scenario.id"
            :value="scenario.id"
          >
            {{ scenario.name }}
          </option>
        </select>
      </label>
      <form class="grid gap-3 sm:grid-cols-2" @submit.prevent="save">
        <label class="grid gap-1 text-sm text-n-slate-12">
          {{ t('AI_AGENT.SCENARIOS.NAME') }}
          <input
            v-model="form.name"
            type="text"
            required
            maxlength="100"
            class="!mb-0"
          />
        </label>
        <label class="grid gap-1 text-sm text-n-slate-12">
          {{ t('AI_AGENT.SCENARIOS.CATEGORY') }}
          <select v-model="form.category" class="!mb-0">
            <option
              v-for="category in CATEGORIES"
              :key="category"
              :value="category"
            >
              {{ t(`AI_AGENT.SCENARIOS.CATEGORIES.${category}`) }}
            </option>
          </select>
        </label>
        <label class="grid gap-1 text-sm text-n-slate-12">
          {{ t('AI_AGENT.SCENARIOS.CONTEXT') }}
          <textarea
            v-model="form.description"
            rows="2"
            maxlength="1000"
            class="!mb-0"
          />
        </label>
        <label class="grid gap-1 text-sm text-n-slate-12">
          {{ t('AI_AGENT.SCENARIOS.EXPECTATION') }}
          <textarea
            v-model="form.expectation"
            rows="2"
            maxlength="1000"
            class="!mb-0"
          />
        </label>
        <label class="grid gap-1 text-sm text-n-slate-12 sm:col-span-2">
          {{ t('AI_AGENT.SCENARIOS.MESSAGES') }}
          <textarea
            v-model="form.turns"
            required
            rows="3"
            maxlength="12000"
            class="!mb-0"
          />
        </label>
        <details class="sm:col-span-2">
          <summary class="cursor-pointer text-sm text-n-slate-12">
            {{ t('AI_AGENT.CENTRAL.LAB.SETUP') }}
          </summary>
          <label class="mt-2 grid gap-1 text-sm text-n-slate-12">
            {{ t('AI_AGENT.CENTRAL.LAB.FICTIONAL_NAME') }}
            <input
              v-model="form.memory"
              type="text"
              maxlength="200"
              class="!mb-0"
            />
          </label>
          <label class="mt-2 grid gap-1 text-sm text-n-slate-12">
            {{ t('AI_AGENT.SCENARIOS.RECORDINGS') }}
            <textarea
              v-model="form.recordings"
              rows="3"
              maxlength="32000"
              class="!mb-0"
            />
          </label>
        </details>
        <fieldset class="grid gap-1 text-sm sm:col-span-2">
          <legend>{{ t('AI_AGENT.SCENARIOS.CHECKS') }}</legend>
          <label
            v-for="key in CRITERIA"
            :key="key"
            class="flex items-center gap-2"
          >
            <input
              v-model="form.criteria"
              type="checkbox"
              :value="key"
              class="!mb-0"
            />
            {{ t(`AI_AGENT.SCENARIOS.CRITERIA.${key}`) }}
          </label>
        </fieldset>
        <div class="flex flex-wrap gap-2">
          <Button
            type="submit"
            sm
            outline
            slate
            :label="t('AI_AGENT.SCENARIOS.SAVE')"
          />
          <Button
            v-if="selected"
            type="button"
            sm
            ghost
            ruby
            :label="t('AI_AGENT.SCENARIOS.DELETE')"
            @click="deleteDialog.open()"
          />
        </div>
      </form>
      <div
        v-if="selected"
        class="grid gap-3 border-t border-n-weak pt-3 sm:grid-cols-2"
      >
        <label class="grid gap-1 text-sm text-n-slate-12">
          {{ t('AI_AGENT.CENTRAL.LAB.VERSION') }}
          <select v-model="firstVersion" class="!mb-0">
            <option value="">
              {{ t('AI_AGENT.SCENARIOS.CHOOSE_VERSION') }}
            </option>
            <option
              v-for="option in versions"
              :key="option.value"
              :value="option.value"
            >
              {{ option.label }}
            </option>
          </select>
        </label>
        <label class="grid gap-1 text-sm text-n-slate-12">
          {{ t('AI_AGENT.SCENARIOS.COMPARE_VERSION') }}
          <select v-model="secondVersion" class="!mb-0">
            <option value="">{{ t('AI_AGENT.SCENARIOS.SINGLE') }}</option>
            <option
              v-for="option in versions"
              :key="option.value"
              :value="option.value"
            >
              {{ option.label }}
            </option>
          </select>
        </label>
        <Button
          class="justify-self-start"
          sm
          :disabled="!canRun"
          :label="t('AI_AGENT.SCENARIOS.RUN')"
          @click="run"
        />
        <label
          v-if="executions.length"
          class="grid gap-1 text-sm text-n-slate-12"
        >
          {{ t('AI_AGENT.SCENARIOS.HISTORY') }}
          <select class="!mb-0" @change="viewExecution">
            <option value="">{{ t('AI_AGENT.SCENARIOS.CHOOSE_RUN') }}</option>
            <option v-for="item in executions" :key="item.id" :value="item.id">
              {{ new Date(item.created_at).toLocaleString(interfaceLocale()) }}
            </option>
          </select>
        </label>
      </div>
    </fieldset>

    <p v-if="execution" class="mt-3 text-sm text-n-slate-11">
      {{ t('AI_AGENT.SCENARIOS.REPLAY_METRICS') }}
    </p>
    <div v-if="execution" class="mt-3 grid gap-4 lg:grid-cols-2">
      <article
        v-for="result in execution.results"
        :key="result.version_id"
        class="min-w-0 border-t border-n-weak pt-3"
      >
        <h3 class="text-sm font-semibold text-n-slate-12">
          {{
            t('AI_AGENT.SCENARIOS.RESULT_VERSION', {
              number: result.version_number,
              status: t(
                `AI_AGENT.SCENARIOS.VERSION_STATUS.${result.version_status}`
              ),
            })
          }}
        </h3>
        <p v-if="form.expectation" class="break-words text-sm text-n-slate-11">
          {{ form.expectation }}
        </p>
        <ol class="m-0 list-decimal space-y-3 ps-5">
          <li
            v-for="(turn, index) in result.turns"
            :key="index"
            class="text-sm text-n-slate-12"
          >
            <p class="m-0 whitespace-pre-wrap break-words">{{ turn.reply }}</p>
            <p v-if="turn.handoff" class="m-0 break-words text-n-amber-11">
              {{ turn.handoff_reason }}
            </p>
            <p
              v-if="turn.diagnostics.codes.length"
              class="m-0 break-words text-n-ruby-11"
            >
              {{ turn.diagnostics.codes.join(', ') }}
            </p>
            <p class="m-0 text-xs text-n-slate-11">
              {{ t('AI_AGENT.TEST.DIAG.CALLS') }} · {{ turn.diagnostics.calls }}
            </p>
            <p
              v-if="turn.diagnostics.retrieved_sources.length"
              class="m-0 text-xs text-n-slate-11"
            >
              {{ t('AI_AGENT.CENTRAL.LAB.RETRIEVED') }} ·
              {{
                turn.diagnostics.retrieved_sources
                  .map(source => source.title)
                  .join(', ')
              }}
            </p>
            <p
              v-if="turn.diagnostics.cited_sources.length"
              class="m-0 text-xs text-n-slate-11"
            >
              {{ t('AI_AGENT.CENTRAL.LAB.CITED') }} ·
              {{
                turn.diagnostics.cited_sources
                  .map(source => source.title)
                  .join(', ')
              }}
            </p>
          </li>
        </ol>
        <ul class="m-0 mt-3 list-none text-sm">
          <li v-for="(pass, criterion) in result.checks" :key="criterion">
            {{ t(`AI_AGENT.SCENARIOS.CRITERIA.${criterion}`) }}
            ·
            {{
              t(pass ? 'AI_AGENT.SCENARIOS.PASS' : 'AI_AGENT.SCENARIOS.FAIL')
            }}
          </li>
        </ul>
      </article>
    </div>
    <Dialog
      ref="deleteDialog"
      type="alert"
      :title="t('AI_AGENT.SCENARIOS.DELETE')"
      :description="t('AI_AGENT.SCENARIOS.DELETE_HELP')"
      :confirm-button-label="t('AI_AGENT.SCENARIOS.DELETE')"
      :is-loading="busy"
      @confirm="remove"
    />
  </details>
</template>
