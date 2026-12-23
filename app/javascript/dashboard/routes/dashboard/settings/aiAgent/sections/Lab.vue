<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { toRecording } from '../recordings';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Button from 'dashboard/components-next/button/Button.vue';
import TestChat from '../components/TestChat.vue';
import ScenarioPanel from '../components/ScenarioPanel.vue';
import PaidLab from '../components/PaidLab.vue';

const props = defineProps({
  agent: { type: Object, required: true },
});

const { t } = useI18n();
const store = useAiAgentsStore();
const versions = ref([]);
const version = ref('');
const draftRevision = ref('');
const channel = ref('');
const loading = ref(true);
const error = ref('');
const fictionalName = ref('');
const fictionalCity = ref('');
const recording = ref('');
let loadToken = 0;

const initialMemory = computed(() => ({
  facts: Object.fromEntries(
    [
      ['name', fictionalName.value.trim()],
      ['city', fictionalCity.value.trim()],
    ]
      .filter(([, value]) => value)
      .map(([key, value]) => [key, { value, status: 'confirmed' }])
  ),
}));

const clearMemory = () => {
  fictionalName.value = '';
  fictionalCity.value = '';
};

watch([version, channel], clearMemory);

const refreshVersions = async () => {
  loadToken += 1;
  const token = loadToken;
  loading.value = !versions.value.length;
  error.value = '';
  try {
    const [draft, history] = await Promise.all([
      store.fetchDraft(props.agent.id),
      store.fetchVersions(props.agent.id),
    ]);
    if (token !== loadToken) return;
    draftRevision.value = draft.draft?.revision || '';
    versions.value = [
      ...(draft.draft
        ? [{ value: 'draft', label: t('AI_AGENT.CENTRAL.LAB.VERSIONS.draft') }]
        : []),
      ...history.map(item => ({
        value: String(item.id),
        label: t(
          item.status === 'published'
            ? 'AI_AGENT.CENTRAL.LAB.PUBLISHED_NUMBER'
            : 'AI_AGENT.CENTRAL.LAB.HISTORICAL_NUMBER',
          { number: item.number }
        ),
      })),
    ];
    if (!versions.value.some(item => item.value === version.value))
      version.value = versions.value[0]?.value || '';
  } catch (e) {
    if (token === loadToken) error.value = e.message;
  } finally {
    if (token === loadToken) loading.value = false;
  }
};

const runPreview = (messages, memory) =>
  store.replayTurn(props.agent.id, {
    version: version.value,
    channel_id: channel.value || undefined,
    simulation: {
      messages,
      memory: memory || initialMemory.value,
      recordings: recording.value.trim() ? [toRecording(recording.value)] : [],
    },
  });

onMounted(refreshVersions);
defineExpose({ refreshVersions });
</script>

<template>
  <section class="flex min-w-0 flex-col gap-4">
    <header>
      <h2 class="m-0 text-sm font-semibold text-n-slate-12">
        {{ t('AI_AGENT.CENTRAL.LAB.TITLE') }}
      </h2>
      <p class="m-0 text-sm text-n-slate-11">
        {{ t('AI_AGENT.CENTRAL.LAB.REPLAY_NOTICE') }}
      </p>
    </header>
    <p v-if="loading" role="status" class="m-0 text-sm text-n-slate-11">
      {{ t('AI_AGENT.CENTRAL.LOADING') }}
    </p>
    <div
      v-else-if="error"
      role="alert"
      class="flex flex-wrap items-center gap-2"
    >
      <span class="text-sm text-n-ruby-11">{{ error }}</span>
      <Button
        sm
        outline
        :label="t('AI_AGENT.CENTRAL.LAB.RETRY')"
        @click="refreshVersions"
      />
    </div>
    <p v-else-if="!versions.length" class="m-0 text-sm text-n-slate-11">
      {{ t('AI_AGENT.CENTRAL.LAB.NO_VERSION') }}
    </p>
    <template v-else>
      <div class="grid gap-3 sm:grid-cols-2">
        <label class="grid min-w-0 gap-1 text-sm text-n-slate-12">
          {{ t('AI_AGENT.CENTRAL.LAB.VERSION') }}
          <select v-model="version" class="!mb-0">
            <option
              v-for="option in versions"
              :key="option.value"
              :value="option.value"
            >
              {{ option.label }}
            </option>
          </select>
        </label>
        <label
          v-if="agent.channels?.length"
          class="grid min-w-0 gap-1 text-sm text-n-slate-12"
        >
          {{ t('AI_AGENT.CENTRAL.LAB.CHANNEL') }}
          <select v-model="channel" class="!mb-0">
            <option value="">
              {{ t('AI_AGENT.CENTRAL.LAB.DEFAULT_CHANNEL') }}
            </option>
            <option
              v-for="item in agent.channels"
              :key="item.id"
              :value="item.id"
            >
              {{ item.inboxName }}
            </option>
          </select>
        </label>
      </div>
      <details class="border-y border-n-weak py-3">
        <summary class="cursor-pointer text-sm font-medium text-n-slate-12">
          {{ t('AI_AGENT.CENTRAL.LAB.SETUP') }}
        </summary>
        <div class="mt-3 grid gap-3 sm:grid-cols-2">
          <label class="grid gap-1 text-sm text-n-slate-11">
            {{ t('AI_AGENT.CENTRAL.LAB.FICTIONAL_NAME') }}
            <input
              v-model="fictionalName"
              type="text"
              maxlength="200"
              class="!mb-0"
            />
          </label>
          <label class="grid gap-1 text-sm text-n-slate-11">
            {{ t('AI_AGENT.CENTRAL.LAB.FICTIONAL_CITY') }}
            <input
              v-model="fictionalCity"
              type="text"
              maxlength="200"
              class="!mb-0"
            />
          </label>
          <label class="grid gap-1 text-sm text-n-slate-11 sm:col-span-2">
            {{ t('AI_AGENT.CENTRAL.LAB.RECORDING') }}
            <textarea
              v-model="recording"
              rows="3"
              maxlength="8000"
              class="!mb-0"
            />
          </label>
        </div>
      </details>
      <TestChat
        :key="`${version}-${channel}`"
        :reset-key="version === 'draft' ? draftRevision : ''"
        :agent-name="agent.name"
        :run-preview="runPreview"
        can-test
        @restart="clearMemory"
      />
      <ScenarioPanel :agent-id="agent.id" :versions="versions" />
      <PaidLab :agent-id="agent.id" :version="version" :channel="channel" />
    </template>
  </section>
</template>
