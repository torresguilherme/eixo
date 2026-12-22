<script setup>
import { ref, computed, onMounted, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Button from 'dashboard/components-next/button/Button.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';

const props = defineProps({
  agentId: { type: Number, default: null },
});

const { t } = useI18n();
const store = useAiAgentsStore();

const sources = ref([]);
const pendingPublish = ref(false);
const loading = ref(false);

// The form for a new typed text, which needs no file.
const draft = ref({ name: '', text: '' });
const fileInput = ref(null);

const ERROR_CODES = [
  'unknown_type',
  'too_large',
  'too_many_entries',
  'too_large_uncompressed',
  'corrupt_archive',
  'corrupt_file',
  'macro',
  'legacy_office',
  'scanned_pdf',
  'encrypted_pdf',
  'no_text',
  'no_records',
  'internal_error',
];

const failureText = source => {
  const code = source.failureReason;
  return ERROR_CODES.includes(code)
    ? t(`AI_AGENT.KNOWLEDGE.FAILURE.${code.toUpperCase()}`)
    : '';
};

const statusLabel = source => {
  if (source.discarded) return t('AI_AGENT.KNOWLEDGE.INACTIVE');
  if (source.status === 'ready')
    return source.active
      ? t('AI_AGENT.KNOWLEDGE.READY')
      : t('AI_AGENT.KNOWLEDGE.INACTIVE');
  if (source.status === 'failed') return t('AI_AGENT.KNOWLEDGE.FAILED');
  return t('AI_AGENT.KNOWLEDGE.PENDING');
};

const sourceCount = computed(() => sources.value.filter(s => !s.discarded));

const replace = updated =>
  sources.value.map(s => (s.id === updated.id ? updated : s));

const load = async () => {
  if (!props.agentId) return;
  loading.value = true;
  const result = await store.fetchKnowledgeSources(props.agentId);
  if (result?.sources) {
    sources.value = result.sources;
    pendingPublish.value = Boolean(result.meta?.pendingPublish);
  }
  loading.value = false;
};

watch(() => props.agentId, load);

const addText = async () => {
  if (!draft.value.text.trim()) return;
  const created = await store.createKnowledgeSource(props.agentId, {
    kind: 'text',
    name: draft.value.name || t('AI_AGENT.KNOWLEDGE.ADD_TEXT'),
    text: draft.value.text,
  });
  if (created && typeof created === 'object') {
    sources.value = [created, ...sources.value];
    draft.value = { name: '', text: '' };
    pendingPublish.value = true;
    useAlert(t('AI_AGENT.SAVED'));
  }
};

const uploadFile = async event => {
  const file = event.target.files[0];
  if (!file) return;
  const created = await store.createKnowledgeSource(props.agentId, {
    kind: 'document',
    name: file.name,
    file,
  });
  if (created && typeof created === 'object') {
    sources.value = [created, ...sources.value];
    pendingPublish.value = true;
    useAlert(t('AI_AGENT.SAVED'));
  } else {
    useAlert(t('AI_AGENT.KNOWLEDGE.UPLOAD_ERROR'));
  }
  event.target.value = '';
};

const toggleActive = async source => {
  const updated = await store.updateKnowledgeSource(props.agentId, source.id, {
    active: !source.active,
  });
  if (updated && typeof updated === 'object') replace(updated);
};

const remove = async source => {
  // eslint-disable-next-line no-alert
  if (!window.confirm(t('AI_AGENT.KNOWLEDGE.CONFIRM_DELETE'))) return;
  if (await store.destroyKnowledgeSource(props.agentId, source.id)) {
    sources.value = sources.value.filter(s => s.id !== source.id);
  }
};

const reprocess = async source => {
  const updated = await store.reprocessKnowledgeSource(
    props.agentId,
    source.id
  );
  if (updated && typeof updated === 'object') replace(updated);
};

onMounted(load);
</script>

<template>
  <div class="flex flex-col gap-3">
    <div class="flex flex-col gap-0.5">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('AI_AGENT.KNOWLEDGE.TITLE') }}
      </span>
      <span class="text-xs text-n-slate-11">
        {{ t('AI_AGENT.KNOWLEDGE.HELP') }}
      </span>
    </div>

    <p
      v-if="pendingPublish"
      class="px-3 py-2 m-0 text-xs rounded-lg bg-n-alpha-1 text-n-slate-11"
    >
      {{ t('AI_AGENT.KNOWLEDGE.PENDING_PUBLISH_ONE') }}
    </p>

    <p
      v-if="!sourceCount.length"
      class="px-3 py-4 m-0 text-xs text-center rounded-lg bg-n-alpha-1 text-n-slate-10"
    >
      {{ t('AI_AGENT.KNOWLEDGE.EMPTY') }}
    </p>

    <ul v-else class="flex flex-col gap-2 m-0 list-none">
      <li
        v-for="source in sourceCount"
        :key="source.id"
        class="flex items-start gap-3 p-3 rounded-lg outline outline-1 -outline-offset-1 outline-n-weak"
      >
        <div class="flex flex-col flex-1 min-w-0 gap-0.5">
          <div class="flex items-center gap-2">
            <span class="text-sm truncate text-n-slate-12">
              {{ source.name }}
            </span>
            <span class="text-xs text-n-slate-10">{{
              statusLabel(source)
            }}</span>
          </div>
          <span
            v-if="source.status === 'failed'"
            class="text-xs text-n-ruby-11"
          >
            {{ failureText(source) }}
          </span>
          <span
            v-else-if="source.currentRevision?.recordCount"
            class="text-xs text-n-slate-10"
          >
            {{
              t('AI_AGENT.KNOWLEDGE.RECORDS', {
                count: source.currentRevision.recordCount,
              })
            }}
          </span>
          <span
            v-else-if="source.currentRevision?.pageCount"
            class="text-xs text-n-slate-10"
          >
            {{
              t('AI_AGENT.KNOWLEDGE.PAGES', {
                count: source.currentRevision.pageCount,
              })
            }}
          </span>
        </div>

        <div class="flex items-center flex-shrink-0 gap-1">
          <Switch
            :model-value="source.active && !source.discarded"
            :disabled="source.discarded"
            :aria-label="
              t('AI_AGENT.KNOWLEDGE.USE_SOURCE', { name: source.name })
            "
            @change="toggleActive(source)"
          />
          <Button
            ghost
            slate
            sm
            icon="i-lucide-refresh-cw"
            :aria-label="t('AI_AGENT.KNOWLEDGE.REPROCESS')"
            :title="t('AI_AGENT.KNOWLEDGE.REPROCESS')"
            @click="reprocess(source)"
          />
          <Button
            ghost
            ruby
            sm
            icon="i-lucide-trash-2"
            :aria-label="t('AI_AGENT.KNOWLEDGE.DELETE')"
            :title="t('AI_AGENT.KNOWLEDGE.DELETE')"
            @click="remove(source)"
          />
        </div>
      </li>
    </ul>

    <div class="flex flex-wrap items-center gap-2">
      <input
        ref="fileInput"
        type="file"
        class="hidden"
        accept=".pdf,.docx,.xlsx,.csv,.txt,.md"
        @change="uploadFile"
      />
      <Button
        outline
        slate
        sm
        icon="i-lucide-paperclip"
        :label="t('AI_AGENT.KNOWLEDGE.ADD_FILE')"
        @click="fileInput?.click()"
      />
      <span class="text-xs text-n-slate-10">
        {{ t('AI_AGENT.KNOWLEDGE.FILE_HINT') }}
      </span>
    </div>

    <div
      class="flex flex-col gap-2 p-3 rounded-lg outline outline-1 -outline-offset-1 outline-n-weak"
    >
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('AI_AGENT.KNOWLEDGE.ADD_TEXT') }}
      </span>
      <input
        v-model="draft.name"
        type="text"
        class="w-full px-2 py-1 text-sm border rounded-md bg-n-alpha-1 border-n-weak text-n-slate-12"
        :placeholder="t('AI_AGENT.KNOWLEDGE.NAME_PLACEHOLDER')"
        :maxlength="255"
      />
      <TextArea
        v-model="draft.text"
        :placeholder="t('AI_AGENT.KNOWLEDGE.TEXT_PLACEHOLDER')"
        :max-length="5000"
        min-height="4rem"
        auto-height
      />
      <Button
        outline
        slate
        sm
        class="self-start"
        icon="i-lucide-plus"
        :label="t('AI_AGENT.KNOWLEDGE.ADD_TEXT')"
        :disabled="!draft.text.trim()"
        @click="addText"
      />
    </div>
  </div>
</template>
