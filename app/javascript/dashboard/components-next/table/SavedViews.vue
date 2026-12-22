<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import {
  recordCommands,
  usePageCommands,
} from 'dashboard/modules/command-bar/composables/usePageCommands';
import { useMapGetter } from 'dashboard/composables/store';
import { useListLoad } from 'dashboard/composables/useListLoad';
import { useUISettings } from 'dashboard/composables/useUISettings';
import { useAlert } from 'dashboard/composables';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import SavedViewDialog from 'dashboard/components-next/filter/SavedViewDialog.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import CustomViewsAPI from 'dashboard/api/customViews';
import { CRM_UNASSIGNED } from 'dashboard/helper/crm/constants';

const props = defineProps({
  filters: { type: Object, required: true },
  keys: { type: Array, required: true },
  columns: { type: Array, default: () => [] },
  type: { type: String, default: 'deal' },
});

const emit = defineEmits(['apply']);
const { t } = useI18n();
const { uiSettings } = useUISettings();
const currentUser = useMapGetter('getCurrentUser');
const { isPending, loadError, load } = useListLoad();
const views = ref([]);
const selectedId = ref('');
const selectedLegacy = ref('');
const editor = ref(null);
const confirmDelete = ref(null);
const pending = ref(false);
const operation = ref(null);
let mounted = true;

const pickFilters = source =>
  Object.fromEntries(props.keys.map(key => [key, source[key] ?? '']));

const builtIn = computed(() =>
  props.type === 'deal'
    ? [
        {
          id: 'mine-open',
          name: t('CRM.VIEWS.MINE_OPEN'),
          query: { status: 'open', assigneeId: currentUser.value?.id || '' },
        },
        { id: 'open', name: t('CRM.VIEWS.OPEN'), query: { status: 'open' } },
        { id: 'won', name: t('CRM.VIEWS.WON'), query: { status: 'won' } },
        {
          id: 'unassigned',
          name: t('CRM.COMMON.UNASSIGNED'),
          query: { assigneeId: CRM_UNASSIGNED },
        },
      ]
    : []
);

const matches = query =>
  props.keys.every(
    key => String(query[key] ?? '') === String(props.filters[key] ?? '')
  );
const matchesColumns = query =>
  JSON.stringify(query.columns || []) === JSON.stringify(props.columns);

const legacyViews = computed(() =>
  props.type === 'deal' ? uiSettings.value.crm_deals_saved_views || [] : []
);
const selectedView = computed(() =>
  views.value.find(view => view.id === selectedId.value)
);
const viewGroups = computed(() =>
  [false, true]
    .map(shared => ({
      label: shared ? t('CRM.VIEWS.SHARED') : t('CRM.VIEWS.PERSONAL'),
      options: views.value
        .filter(view => view.shared === shared)
        .map(view => ({ value: view.id, label: view.name })),
    }))
    .filter(group => group.options.length)
);

const fetchViews = () =>
  load(async signal => {
    const { data } = await CustomViewsAPI.getCustomViewsByFilterType(
      props.type,
      signal
    );
    if (!signal.aborted) {
      views.value = data;
      if (!selectedView.value) selectedId.value = '';
    }
  });

const apply = view => {
  selectedId.value = typeof view.id === 'number' ? view.id : '';
  emit('apply', pickFilters(view.query), view.query.columns);
};

const start = (mode, view) => {
  operation.value = { mode, view };
  const isEdit = mode === 'edit';
  const isCopy = mode === 'copy';
  const isImport = mode === 'import';
  let title = t('CRM.VIEWS.SAVE_CURRENT');
  if (isEdit) title = t('CRM.VIEWS.EDIT');
  if (isCopy) title = t('CRM.VIEWS.DUPLICATE');
  if (isImport) title = t('CRM.VIEWS.IMPORT');
  editor.value.open({
    title,
    name: isCopy
      ? t('CRM.VIEWS.COPY_NAME', { name: view.name }).slice(0, 255)
      : view?.name,
    shared: isEdit && view.shared,
    canReplaceQuery:
      isEdit && (!matches(view.query) || !matchesColumns(view.query)),
    legacy: isImport,
  });
};

usePageCommands(() => [
  {
    id: 'save_record_view',
    title: t('CRM.VIEWS.SAVE_CURRENT'),
    icon: 'i-lucide-bookmark-plus',
    run: () => start('create'),
  },
  ...recordCommands({
    id: 'apply_record_view',
    title: t('CRM.VIEWS.LABEL'),
    icon: 'i-lucide-bookmark',
    records: [...builtIn.value, ...views.value],
    label: view => view.name,
    run: apply,
  }),
]);

const startRecovery = async id => {
  selectedLegacy.value = id;
  const legacyView = legacyViews.value.find(view => view.id === id);
  start('import', legacyView);
  await nextTick();
  selectedLegacy.value = '';
};

const withMutation = async callback => {
  if (pending.value) return;
  pending.value = true;
  try {
    await callback();
  } catch (error) {
    if (!mounted) return;
    if (error?.response?.status === 409) {
      editor.value.close();
      confirmDelete.value.close();
      await fetchViews();
      useAlert(t('CRM.VIEWS.STALE'));
    } else {
      useAlert(t('CRM.VIEWS.ERROR'));
    }
  } finally {
    pending.value = false;
  }
};

const save = ({ name, shared, replaceQuery }) =>
  withMutation(async () => {
    const { mode, view } = operation.value;
    let query = view?.query || pickFilters(view?.filters || props.filters);
    if (mode === 'create' || replaceQuery) {
      query = {
        ...query,
        ...pickFilters(props.filters),
        ...(props.columns.length ? { columns: props.columns } : {}),
      };
    }

    const payload = {
      custom_filter: { name, shared, query, filter_type: props.type },
    };
    const isEdit = mode === 'edit';
    if (isEdit) payload.custom_filter.lock_version = view.lock_version;
    const { data } = await (isEdit
      ? CustomViewsAPI.update(view.id, payload)
      : CustomViewsAPI.create(payload));
    if (!mounted) return;

    views.value = isEdit
      ? views.value.map(item => (item.id === data.id ? data : item))
      : [...views.value, data];
    apply(data);
    editor.value.close();
    useAlert(t('CRM.VIEWS.SAVED', { name }));
  });

const askDelete = () => {
  operation.value = { mode: 'delete', view: selectedView.value };
  confirmDelete.value.open();
};

const remove = () =>
  withMutation(async () => {
    const { view } = operation.value;
    await CustomViewsAPI.deleteCustomViews(
      view.id,
      props.type,
      view.lock_version
    );
    if (!mounted) return;
    views.value = views.value.filter(item => item.id !== view.id);
    selectedId.value = '';
    confirmDelete.value.close();
    useAlert(t('CRM.VIEWS.DELETED'));
  });

onMounted(fetchViews);
onBeforeUnmount(() => {
  mounted = false;
});
</script>

<template>
  <div
    class="flex flex-wrap items-center gap-1.5"
    role="toolbar"
    :aria-label="t('CRM.VIEWS.LABEL')"
  >
    <button
      v-for="view in builtIn"
      :key="view.id"
      type="button"
      class="h-8 px-2.5 text-xs font-medium rounded-full transition-colors focus-visible:outline-n-brand"
      :class="
        !selectedId && matches(view.query)
          ? 'bg-n-slate-12 text-n-slate-1'
          : 'bg-n-alpha-1 text-n-slate-11 hover:bg-n-alpha-2'
      "
      :aria-pressed="!selectedId && matches(view.query)"
      @click="apply(view)"
    >
      {{ view.name }}
    </button>
    <Select
      v-if="views.length"
      :model-value="selectedId"
      :groups="viewGroups"
      :placeholder="t('CRM.VIEWS.LABEL')"
      :aria-label="t('CRM.VIEWS.LABEL')"
      :disabled="pending"
      class="[&_select]:max-w-56"
      size="sm"
      @update:model-value="id => apply(views.find(view => view.id === id))"
    />
    <Button
      v-if="selectedView?.editable"
      xs
      ghost
      slate
      icon="i-lucide-pencil"
      :aria-label="t('CRM.VIEWS.EDIT')"
      :disabled="pending"
      @click="start('edit', selectedView)"
    />
    <Button
      v-if="selectedView"
      xs
      ghost
      slate
      icon="i-lucide-copy"
      :aria-label="t('CRM.VIEWS.DUPLICATE')"
      :disabled="pending"
      @click="start('copy', selectedView)"
    />
    <Button
      v-if="selectedView?.editable"
      xs
      ghost
      slate
      icon="i-lucide-trash"
      :aria-label="t('CRM.VIEWS.REMOVE', { name: selectedView.name })"
      :disabled="pending"
      @click="askDelete"
    />
    <Button
      xs
      ghost
      slate
      icon="i-lucide-bookmark-plus"
      :label="t('CRM.VIEWS.SAVE_CURRENT')"
      :disabled="pending || isPending"
      @click="start('create')"
    />
    <Select
      v-if="legacyViews.length"
      :model-value="selectedLegacy"
      :options="legacyViews.map(view => ({ value: view.id, label: view.name }))"
      :placeholder="t('CRM.VIEWS.IMPORT')"
      :aria-label="t('CRM.VIEWS.IMPORT')"
      :disabled="pending || isPending"
      class="[&_select]:max-w-56"
      size="sm"
      @update:model-value="startRecovery"
    />
    <Button
      v-if="loadError"
      xs
      ghost
      slate
      icon="i-lucide-rotate-cw"
      :label="t('CRM.VIEWS.RETRY')"
      @click="fetchViews"
    />
    <SavedViewDialog ref="editor" :pending="pending" @save="save" />
    <Dialog
      ref="confirmDelete"
      type="alert"
      :title="t('CRM.VIEWS.REMOVE', { name: operation?.view?.name })"
      :is-loading="pending"
      :disable-close="pending"
      @confirm="remove"
    />
  </div>
</template>
