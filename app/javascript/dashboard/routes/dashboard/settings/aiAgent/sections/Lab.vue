<script setup>
import { ref, computed, onMounted, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import SegmentedControl from '../components/SegmentedControl.vue';
import TestChat from '../components/TestChat.vue';

const props = defineProps({
  agent: { type: Object, required: true },
});
const { t } = useI18n();
const store = useAiAgentsStore();

const version = ref('draft');
const hasDraft = ref(false);
const resetKey = ref('');

// Each time the version under test changes, the test conversation restarts, so
// answers from the draft never mix with the published one.
watch(version, () => {
  resetKey.value = `${Date.now()}`;
});

// Only what the agent will actually use: the draft if there is one, otherwise
// the published version.
const versions = computed(() =>
  hasDraft.value ? ['published', 'draft'] : ['published']
);

const canTest = computed(
  () => store.apiKeyConfigured && Boolean(props.agent.channels?.length)
);

const runPreview = (messages, memory) =>
  store.preview(
    { id: props.agent.id, name: props.agent.name },
    messages,
    memory,
    {
      agentId: props.agent.id,
      version: version.value,
      inboxId: props.agent.channels?.[0]?.inboxId,
    }
  );

const load = async () => {
  const result = await store.fetchDraft(props.agent.id);
  if (result && !(result instanceof Error))
    hasDraft.value = Boolean(result.draft);
};

onMounted(async () => {
  await load();
  if (!hasDraft.value) version.value = 'published';
});
</script>

<template>
  <div class="flex flex-col gap-4">
    <header class="flex flex-wrap items-center justify-between gap-3">
      <div class="flex flex-col gap-0.5 min-w-0">
        <h2 class="m-0 text-sm font-semibold text-n-slate-12">
          {{ t('AI_AGENT.CENTRAL.LAB.TITLE') }}
        </h2>
        <span class="text-xs text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.LAB.HELP') }}
        </span>
      </div>
      <SegmentedControl
        v-if="versions.length > 1"
        v-model="version"
        :label="t('AI_AGENT.CENTRAL.LAB.VERSION')"
        :options="versions"
        :option-label="key => t(`AI_AGENT.CENTRAL.LAB.VERSIONS.${key}`)"
      />
    </header>

    <p
      class="flex items-start gap-2 p-3 m-0 text-xs rounded-lg bg-n-alpha-2 text-n-slate-11"
    >
      <span class="i-lucide-key-round size-4 flex-shrink-0" />
      {{ t('AI_AGENT.CENTRAL.LAB.PROVIDER_NOTICE') }}
    </p>

    <p v-if="!canTest" class="m-0 text-xs text-n-amber-11">
      {{ t('AI_AGENT.CENTRAL.LAB.NOT_READY') }}
    </p>

    <TestChat
      :agent-name="agent.name"
      :can-test="canTest"
      :run-preview="runPreview"
      :reset-key="resetKey"
    />
  </div>
</template>
