<script setup>
import { interfaceLocale } from 'dashboard/helper/interfaceLocale';
import { ref, computed, onMounted, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import ModuleSearchField from 'dashboard/components-next/page/ModuleSearchField.vue';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import DropdownMenu from 'dashboard/components-next/dropdown-menu/DropdownMenu.vue';
import DropdownFloating from 'dashboard/components-next/dropdown-menu/base/DropdownFloating.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import ConditionsLink from '../components/ConditionsLink.vue';
import KnowledgeStatus from '../components/KnowledgeStatus.vue';
import KnowledgePreviewPanel from '../components/KnowledgePreviewPanel.vue';

const props = defineProps({
  agent: { type: Object, required: true },
});
const emit = defineEmits(['changed']);
const { t } = useI18n();
const store = useAiAgentsStore();

const ACCEPT = '.pdf,.docx,.xlsx,.csv,.txt,.md';
const sources = ref([]);
const pending = ref(false);
const loading = ref(true);
const uploading = ref(false);
const filter = ref('all');
const search = ref('');
const dragging = ref(false);
const fileInput = ref(null);
const previewPanel = ref(null);
const textOpen = ref(false);
const newText = ref({ name: '', text: '' });

const load = async () => {
  if (!props.agent?.id) return;
  loading.value = true;
  try {
    const result = await store.fetchKnowledgeSources(props.agent.id);
    sources.value = result.sources;
    pending.value = Boolean(result.meta?.pendingPublish);
  } catch (error) {
    useAlert(error.message);
  } finally {
    loading.value = false;
  }
};

// Runs a change and shows what is saved now, or says why it did not work.
const change = async task => {
  try {
    await task();
  } catch (error) {
    useAlert(error.message);
    return false;
  }
  await load();
  emit('changed');
  return true;
};

const statusOf = source => {
  if (source.discarded) return 'discarded';
  if (source.expiresAt && source.expiresAt * 1000 < Date.now())
    return 'expired';
  if (source.status === 'ready') {
    if (!source.active) return 'disabled';
    return source.included === false ? 'left_out' : 'available';
  }
  if (source.status === 'failed') return 'failed';
  if (source.status === 'processing') return 'processing';
  return 'waiting';
};

const filtered = computed(() =>
  sources.value.filter(source => {
    const status = statusOf(source);
    const matchesFilter =
      filter.value === 'all' ||
      (filter.value === 'conflict'
        ? source.conflicts?.length
        : status === filter.value);
    const matchesSearch =
      !search.value ||
      source.name.toLowerCase().includes(search.value.toLowerCase());
    return matchesFilter && matchesSearch;
  })
);

const filterOptions = computed(() => [
  { value: 'all', label: t('AI_AGENT.CENTRAL.KNOWLEDGE.FILTERS.ALL') },
  {
    value: 'available',
    label: t('AI_AGENT.CENTRAL.KNOWLEDGE.FILTERS.AVAILABLE'),
  },
  { value: 'waiting', label: t('AI_AGENT.CENTRAL.KNOWLEDGE.FILTERS.WAITING') },
  {
    value: 'conflict',
    label: t('AI_AGENT.CENTRAL.KNOWLEDGE.FILTERS.CONFLICT'),
  },
  { value: 'failed', label: t('AI_AGENT.CENTRAL.KNOWLEDGE.FILTERS.FAILED') },
]);

const upload = async files => {
  const list = Array.from(files || []).filter(Boolean);
  if (!list.length) return;
  uploading.value = true;
  const results = await Promise.allSettled(
    list.map(file => store.createKnowledgeSource(props.agent.id, { file }))
  );
  results
    .filter(result => result.status === 'rejected')
    .forEach(result => useAlert(result.reason.message));
  uploading.value = false;
  // The same file can be chosen again after a failure.
  if (fileInput.value) fileInput.value.value = '';
  await load();
  emit('changed');
};

const onDrop = event => {
  dragging.value = false;
  upload(event.dataTransfer?.files);
};

const addText = async () => {
  if (!newText.value.name.trim() || !newText.value.text.trim()) return;
  const saved = await change(() =>
    store.createKnowledgeSource(props.agent.id, {
      name: newText.value.name.trim(),
      text: newText.value.text,
      kind: 'text',
    })
  );
  if (!saved) return;
  newText.value = { name: '', text: '' };
  textOpen.value = false;
};

const toggleActive = source =>
  change(() =>
    store.updateKnowledgeSource(props.agent.id, source.id, {
      active: !source.active,
    })
  );

// A discarded draft leaves out what was added in it; this puts the source back in a draft.
const include = source =>
  change(() =>
    store.updateKnowledgeSource(props.agent.id, source.id, { include: true })
  );

const reprocess = source =>
  change(() => store.reprocessKnowledgeSource(props.agent.id, source.id));

const deleteDialog = ref(null);
const deleting = ref(null);
const askDelete = source => {
  deleting.value = source;
  deleteDialog.value?.open();
};
const remove = async () => {
  await change(() =>
    store.destroyKnowledgeSource(props.agent.id, deleting.value.id)
  );
  deleteDialog.value?.close();
};

const actionsFor = source => [
  ...(statusOf(source) === 'left_out'
    ? [
        {
          label: t('AI_AGENT.CENTRAL.KNOWLEDGE.ACTIONS.INCLUDE'),
          action: 'include',
          icon: 'i-lucide-plus',
        },
      ]
    : []),
  {
    label: t('AI_AGENT.CENTRAL.KNOWLEDGE.ACTIONS.VIEW'),
    action: 'view',
    icon: 'i-lucide-eye',
  },
  ...(source.conflicts?.length
    ? [
        {
          label: t('AI_AGENT.CENTRAL.KNOWLEDGE.ACTIONS.CONFLICTS'),
          action: 'view',
          icon: 'i-lucide-alert-triangle',
        },
      ]
    : []),
  {
    label: t('AI_AGENT.CENTRAL.KNOWLEDGE.ACTIONS.REPROCESS'),
    action: 'reprocess',
    icon: 'i-lucide-refresh-cw',
    disabled: source.status === 'processing',
  },
  {
    label: t('AI_AGENT.CENTRAL.KNOWLEDGE.ACTIONS.REPLACE'),
    action: 'replace',
    icon: 'i-lucide-replace',
  },
  {
    label: t('AI_AGENT.CENTRAL.KNOWLEDGE.ACTIONS.DELETE'),
    action: 'delete',
    icon: 'i-lucide-trash-2',
  },
];

const openMenuId = ref(null);
const menuTrigger = ref(null);
const toggleMenu = (event, source) => {
  menuTrigger.value = event.currentTarget;
  openMenuId.value = openMenuId.value === source.id ? null : source.id;
};

const onAction = ({ action }, source) => {
  openMenuId.value = null;
  if (action === 'view') previewPanel.value?.open(source);
  if (action === 'include') include(source);
  if (action === 'reprocess') reprocess(source);
  if (action === 'replace') {
    const input = document.createElement('input');
    input.type = 'file';
    input.accept = ACCEPT;
    input.onchange = async () => {
      const file = input.files?.[0];
      if (!file) return;
      await change(() =>
        store.updateKnowledgeSource(props.agent.id, source.id, { file })
      );
    };
    input.click();
  }
  if (action === 'delete') askDelete(source);
};

const formatDate = value =>
  value ? new Date(value * 1000).toLocaleDateString(interfaceLocale()) : '—';

onMounted(load);
watch(() => props.agent.id, load);
defineExpose({ reload: load });
</script>

<template>
  <div class="flex flex-col gap-4">
    <header class="flex flex-wrap items-center justify-between gap-3">
      <div class="flex flex-col gap-0.5 min-w-0">
        <h2 class="m-0 text-sm font-semibold text-n-slate-12">
          {{ t('AI_AGENT.CENTRAL.KNOWLEDGE.TITLE') }}
        </h2>
        <span class="text-xs text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.KNOWLEDGE.HELP') }}
        </span>
      </div>
      <div class="flex items-center gap-2">
        <Button
          outline
          sm
          icon="i-lucide-type"
          :label="t('AI_AGENT.CENTRAL.KNOWLEDGE.ADD_TEXT')"
          @click="textOpen = !textOpen"
        />
        <Button
          sm
          icon="i-lucide-upload"
          :label="t('AI_AGENT.CENTRAL.KNOWLEDGE.UPLOAD')"
          :is-loading="uploading"
          @click="fileInput?.click()"
        />
      </div>
    </header>

    <p
      v-if="pending"
      class="flex items-start gap-2 p-3 m-0 text-xs rounded-lg bg-n-amber-2 text-n-amber-11"
    >
      <span class="i-lucide-clock size-4 flex-shrink-0" />
      {{ t('AI_AGENT.CENTRAL.KNOWLEDGE.PENDING_PUBLISH') }}
    </p>

    <ConditionsLink />

    <!-- Add typed text -->
    <div
      v-if="textOpen"
      class="flex flex-col gap-3 p-4 rounded-lg outline outline-1 -outline-offset-1 outline-n-weak bg-n-solid-1"
    >
      <Input
        v-model="newText.name"
        :label="t('AI_AGENT.CENTRAL.KNOWLEDGE.TEXT_NAME')"
        :maxlength="255"
      />
      <TextArea
        v-model="newText.text"
        :label="t('AI_AGENT.CENTRAL.KNOWLEDGE.TEXT_BODY')"
        min-height="6rem"
        resize
        auto-height
      />
      <div class="flex items-center gap-2">
        <Button
          sm
          :label="t('AI_AGENT.CENTRAL.KNOWLEDGE.TEXT_ADD')"
          :disabled="!newText.name.trim() || !newText.text.trim()"
          @click="addText"
        />
        <Button
          ghost
          slate
          sm
          :label="t('AI_AGENT.CENTRAL.KNOWLEDGE.TEXT_CANCEL')"
          @click="textOpen = false"
        />
      </div>
    </div>

    <!-- Filters -->
    <div class="flex flex-wrap items-center gap-2">
      <ModuleSearchField
        v-model="search"
        class="flex-1 min-w-[12rem]"
        :label="t('AI_AGENT.CENTRAL.KNOWLEDGE.SEARCH')"
        :placeholder="t('AI_AGENT.CENTRAL.KNOWLEDGE.SEARCH')"
      />
      <Select
        v-model="filter"
        :options="filterOptions"
        size="sm"
        class="w-48"
        :aria-label="t('AI_AGENT.CENTRAL.KNOWLEDGE.FILTERS.LABEL')"
      />
    </div>

    <!-- Table -->
    <div
      class="overflow-hidden rounded-lg outline outline-1 -outline-offset-1 outline-n-weak"
      :class="{ 'outline-n-brand outline-2': dragging }"
      @dragover.prevent="dragging = true"
      @dragleave.prevent="dragging = false"
      @drop.prevent="onDrop"
    >
      <table class="w-full text-sm border-collapse">
        <thead>
          <tr class="text-xs text-start text-n-slate-11 bg-n-alpha-1">
            <th class="px-3 py-2 font-medium text-start">
              {{ t('AI_AGENT.CENTRAL.KNOWLEDGE.COLUMNS.NAME') }}
            </th>
            <th class="hidden px-3 py-2 font-medium text-start sm:table-cell">
              {{ t('AI_AGENT.CENTRAL.KNOWLEDGE.COLUMNS.TYPE') }}
            </th>
            <th class="px-3 py-2 font-medium text-start">
              {{ t('AI_AGENT.CENTRAL.KNOWLEDGE.COLUMNS.STATUS') }}
            </th>
            <th class="hidden px-3 py-2 font-medium text-start md:table-cell">
              {{ t('AI_AGENT.CENTRAL.KNOWLEDGE.COLUMNS.DETAIL') }}
            </th>
            <th class="hidden px-3 py-2 font-medium text-start lg:table-cell">
              {{ t('AI_AGENT.CENTRAL.KNOWLEDGE.COLUMNS.UPDATED') }}
            </th>
            <th class="w-24 px-3 py-2 font-medium text-start">
              {{ t('AI_AGENT.CENTRAL.KNOWLEDGE.COLUMNS.ACTIVE') }}
            </th>
            <th class="w-12 px-3 py-2" />
          </tr>
        </thead>
        <tbody>
          <tr
            v-for="source in filtered"
            :key="source.id"
            class="border-t border-n-weak"
          >
            <td class="px-3 py-2">
              <button
                type="button"
                class="max-w-[16rem] truncate font-medium text-start text-n-slate-12 hover:underline"
                @click="previewPanel?.open(source)"
              >
                {{ source.name }}
              </button>
            </td>
            <td class="hidden px-3 py-2 text-n-slate-11 sm:table-cell">
              {{ t(`AI_AGENT.CENTRAL.KNOWLEDGE.KINDS.${source.kind}`) }}
            </td>
            <td class="px-3 py-2">
              <KnowledgeStatus
                :status="statusOf(source)"
                :failure-reason="source.failureReason"
                :conflicts="source.conflicts?.length || 0"
              />
            </td>
            <td class="hidden px-3 py-2 text-n-slate-11 md:table-cell">
              <span v-if="source.currentRevision?.recordCount">
                {{
                  t('AI_AGENT.CENTRAL.KNOWLEDGE.RECORDS', {
                    count: source.currentRevision.recordCount,
                  })
                }}
              </span>
              <span v-else-if="source.currentRevision?.pageCount">
                {{
                  t('AI_AGENT.CENTRAL.KNOWLEDGE.PAGES', {
                    count: source.currentRevision.pageCount,
                  })
                }}
              </span>
              <span v-else class="text-n-slate-10">—</span>
            </td>
            <td class="hidden px-3 py-2 text-n-slate-11 lg:table-cell">
              {{ formatDate(source.createdAt) }}
            </td>
            <td class="px-3 py-2">
              <Switch
                :model-value="source.active"
                :disabled="source.status !== 'ready'"
                :aria-label="
                  t('AI_AGENT.KNOWLEDGE.USE_SOURCE', { name: source.name })
                "
                @change="toggleActive(source)"
              />
            </td>
            <td class="px-3 py-2">
              <div class="relative flex items-center group">
                <Button
                  ghost
                  slate
                  xs
                  icon="i-lucide-more-vertical"
                  :aria-label="t('AI_AGENT.CENTRAL.KNOWLEDGE.ACTIONS.LABEL')"
                  @click="event => toggleMenu(event, source)"
                />
                <DropdownFloating
                  v-if="openMenuId === source.id"
                  :trigger="() => menuTrigger"
                  @escape="openMenuId = null"
                >
                  <DropdownMenu
                    v-on-clickaway="() => (openMenuId = null)"
                    :menu-items="actionsFor(source)"
                    @action="item => onAction(item, source)"
                  />
                </DropdownFloating>
              </div>
            </td>
          </tr>
          <tr v-if="!filtered.length">
            <td colspan="7" class="px-3 py-10 text-center text-n-slate-11">
              {{
                loading
                  ? t('AI_AGENT.CENTRAL.LOADING')
                  : sources.length
                    ? t('AI_AGENT.CENTRAL.KNOWLEDGE.EMPTY_FILTER')
                    : t('AI_AGENT.CENTRAL.KNOWLEDGE.EMPTY')
              }}
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <input
      ref="fileInput"
      type="file"
      multiple
      :accept="ACCEPT"
      class="hidden"
      @change="event => upload(event.target.files)"
    />

    <p class="m-0 text-xs text-n-slate-10">
      {{ t('AI_AGENT.CENTRAL.KNOWLEDGE.DROP_HELP') }}
    </p>

    <KnowledgePreviewPanel
      ref="previewPanel"
      :agent-id="agent.id"
      @changed="load"
    />
    <Dialog
      ref="deleteDialog"
      type="alert"
      :title="
        t('AI_AGENT.CENTRAL.KNOWLEDGE.DELETE_TITLE', {
          name: deleting?.name || '',
        })
      "
      :description="t('AI_AGENT.CENTRAL.KNOWLEDGE.DELETE_HELP')"
      :confirm-button-label="t('AI_AGENT.CENTRAL.KNOWLEDGE.ACTIONS.DELETE')"
      @confirm="remove"
    />
  </div>
</template>
