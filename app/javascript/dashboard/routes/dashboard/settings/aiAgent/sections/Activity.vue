<script setup>
import { interfaceLocale } from 'dashboard/helper/interfaceLocale';
import { ref, onMounted, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Button from 'dashboard/components-next/button/Button.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import PublishReview from '../components/PublishReview.vue';
import RunsPanel from '../components/RunsPanel.vue';
import KnowledgeGaps from '../components/KnowledgeGaps.vue';

const props = defineProps({
  agent: { type: Object, required: true },
});
const emit = defineEmits(['changed']);
const { t } = useI18n();
const store = useAiAgentsStore();

const versions = ref([]);
const loading = ref(false);
const selected = ref(null);
const expanded = ref(null);
const error = ref('');
const gaps = ref(null);

const load = async () => {
  if (!props.agent?.id) return;
  loading.value = true;
  try {
    versions.value = await store.fetchVersions(props.agent.id);
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
};

const toggle = async version => {
  if (expanded.value === version.id) {
    expanded.value = null;
    return;
  }
  expanded.value = version.id;
  selected.value = null;
  error.value = '';
  try {
    const detail = await store.fetchVersion(props.agent.id, version.id);
    if (expanded.value === version.id) selected.value = detail;
  } catch (e) {
    if (expanded.value === version.id) error.value = e.message;
  }
};

const restore = async version => {
  try {
    await store.restoreVersion(props.agent.id, version.id);
    useAlert(t('AI_AGENT.CENTRAL.ACTIVITY.RESTORED'));
    emit('changed');
  } catch (e) {
    error.value = e.message;
  }
};

const formatDate = value =>
  value ? new Date(value * 1000).toLocaleString(interfaceLocale()) : '—';

onMounted(load);
watch(() => props.agent.id, load);
const reload = () => {
  load();
  gaps.value?.refresh();
};
defineExpose({ reload });
</script>

<template>
  <div class="flex flex-col gap-4">
    <RunsPanel :agent="agent" :versions="versions" />
    <KnowledgeGaps ref="gaps" :agent-id="agent.id" @changed="emit('changed')" />
    <header class="flex flex-col gap-0.5">
      <h2 class="m-0 text-sm font-semibold text-n-slate-12">
        {{ t('AI_AGENT.RUNS.PUBLICATIONS') }}
      </h2>
      <span class="text-xs text-n-slate-11">
        {{ t('AI_AGENT.CENTRAL.ACTIVITY.HELP') }}
      </span>
    </header>

    <p v-if="error" role="alert" class="m-0 text-sm text-n-ruby-11">
      {{ error }}
    </p>
    <div v-if="loading" class="flex items-center justify-center py-8">
      <Spinner :size="24" />
    </div>

    <p v-else-if="!versions.length" class="m-0 text-sm text-n-slate-11">
      {{ t('AI_AGENT.CENTRAL.ACTIVITY.EMPTY') }}
    </p>

    <ul
      v-else
      class="flex flex-col m-0 list-none divide-y rounded-lg outline outline-1 -outline-offset-1 divide-n-weak outline-n-weak"
    >
      <li v-for="version in versions" :key="version.id" class="flex flex-col">
        <button
          type="button"
          class="flex items-center gap-3 w-full px-3 py-2.5 text-start hover:bg-n-alpha-1"
          @click="toggle(version)"
        >
          <span
            class="flex items-center justify-center text-xs font-medium rounded-md size-7 bg-n-alpha-2 text-n-slate-11 shrink-0"
          >
            {{
              t('AI_AGENT.CENTRAL.ACTIVITY.VERSION', { number: version.number })
            }}
          </span>
          <span class="flex flex-col flex-1 min-w-0">
            <span class="text-sm truncate text-n-slate-12">
              {{ version.note || t('AI_AGENT.CENTRAL.ACTIVITY.NO_NOTE') }}
            </span>
            <span class="text-xs text-n-slate-11">
              {{
                version.publishedBy
                  ? t('AI_AGENT.CENTRAL.ACTIVITY.BY', {
                      date: formatDate(version.publishedAt),
                      name: version.publishedBy,
                    })
                  : formatDate(version.publishedAt)
              }}
            </span>
          </span>
          <span
            class="i-lucide-chevron-down size-4 text-n-slate-11 transition-transform shrink-0"
            :class="{ 'rotate-180': expanded === version.id }"
          />
        </button>

        <div
          v-if="expanded === version.id"
          class="flex flex-col gap-3 px-3 pb-3"
        >
          <div v-if="!selected" class="flex items-center justify-center py-4">
            <Spinner :size="20" />
          </div>
          <template v-else>
            <PublishReview :changes="selected.changes || []" note-hidden />
            <div class="flex items-center gap-2">
              <Button
                outline
                slate
                sm
                :label="t('AI_AGENT.CENTRAL.ACTIVITY.RESTORE')"
                @click="restore(version)"
              />
              <span class="text-xs text-n-slate-11">
                {{ t('AI_AGENT.CENTRAL.ACTIVITY.RESTORE_HELP') }}
              </span>
            </div>
          </template>
        </div>
      </li>
    </ul>
  </div>
</template>
