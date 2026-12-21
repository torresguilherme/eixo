<script setup>
import { computed, nextTick, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useMapGetter } from 'dashboard/composables/store';
import { useUISettings } from 'dashboard/composables/useUISettings';
import { useAlert } from 'dashboard/composables';
import Button from 'dashboard/components-next/button/Button.vue';
import { CRM_UNASSIGNED } from 'dashboard/helper/crm/constants';

// Saved views, as in monday/Attio: ready-made views plus the person's own
// filter combinations, one click away. Own views live in the user's UI
// settings, so they follow them across devices.
const props = defineProps({
  filters: { type: Object, required: true },
  // Keys that make up a view (the rest, such as the page, are left alone).
  keys: { type: Array, required: true },
  storageKey: { type: String, required: true },
});

const emit = defineEmits(['apply']);

const { t } = useI18n();
const { uiSettings, updateUISettings } = useUISettings();
const currentUser = useMapGetter('getCurrentUser');

const isNaming = ref(false);
const viewName = ref('');
const nameInput = ref(null);

const MAX_VIEWS = 12;

const blank = () => Object.fromEntries(props.keys.map(key => [key, '']));
const pick = source =>
  Object.fromEntries(props.keys.map(key => [key, source[key] ?? '']));

const builtIn = computed(() => [
  {
    id: 'mine-open',
    name: t('CRM.VIEWS.MINE_OPEN'),
    filters: {
      ...blank(),
      status: 'open',
      assigneeId: currentUser.value?.id || '',
    },
  },
  {
    id: 'open',
    name: t('CRM.VIEWS.OPEN'),
    filters: { ...blank(), status: 'open' },
  },
  {
    id: 'won',
    name: t('CRM.VIEWS.WON'),
    filters: { ...blank(), status: 'won' },
  },
  {
    id: 'unassigned',
    name: t('CRM.COMMON.UNASSIGNED'),
    filters: { ...blank(), assigneeId: CRM_UNASSIGNED },
  },
]);

const ownViews = computed(() => uiSettings.value[props.storageKey] || []);

const sameFilters = (a, b) =>
  props.keys.every(key => String(a[key] ?? '') === String(b[key] ?? ''));

const activeId = computed(
  () =>
    [...builtIn.value, ...ownViews.value].find(view =>
      sameFilters(view.filters, props.filters)
    )?.id || null
);

const canSave = computed(
  () =>
    props.keys.some(key => props.filters[key]) &&
    !activeId.value &&
    ownViews.value.length < MAX_VIEWS
);

const apply = view => emit('apply', { ...blank(), ...view.filters });

const startNaming = async () => {
  isNaming.value = true;
  await nextTick();
  nameInput.value?.focus();
};

const save = () => {
  const name = viewName.value.trim();
  if (!name) return;
  const view = { id: `own-${Date.now()}`, name, filters: pick(props.filters) };
  updateUISettings({ [props.storageKey]: [...ownViews.value, view] });
  useAlert(t('CRM.VIEWS.SAVED', { name }));
  isNaming.value = false;
  viewName.value = '';
};

const remove = view =>
  updateUISettings({
    [props.storageKey]: ownViews.value.filter(item => item.id !== view.id),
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
      class="h-7 px-2.5 text-xs font-medium rounded-full transition-colors"
      :class="
        activeId === view.id
          ? 'bg-n-slate-12 text-n-slate-1'
          : 'bg-n-alpha-1 text-n-slate-11 hover:bg-n-alpha-2'
      "
      :aria-pressed="activeId === view.id"
      @click="apply(view)"
    >
      {{ view.name }}
    </button>
    <span
      v-for="view in ownViews"
      :key="view.id"
      class="inline-flex items-center h-7 text-xs font-medium rounded-full"
      :class="
        activeId === view.id
          ? 'bg-n-brand-solid text-white'
          : 'bg-n-brand/10 text-n-blue-11'
      "
    >
      <button
        type="button"
        class="h-full ps-2.5 pe-1"
        :aria-pressed="activeId === view.id"
        @click="apply(view)"
      >
        <span class="i-lucide-bookmark size-3 me-1 align-[-2px]" />
        {{ view.name }}
      </button>
      <button
        type="button"
        class="flex items-center h-full pe-2 opacity-60 hover:opacity-100"
        :aria-label="t('CRM.VIEWS.REMOVE', { name: view.name })"
        @click="remove(view)"
      >
        <span class="i-lucide-x size-3" />
      </button>
    </span>
    <form
      v-if="isNaming"
      class="inline-flex items-center gap-1"
      @submit.prevent="save"
      @keydown.esc="isNaming = false"
    >
      <input
        ref="nameInput"
        v-model="viewName"
        type="text"
        maxlength="40"
        :placeholder="t('CRM.VIEWS.NAME_PLACEHOLDER')"
        :aria-label="t('CRM.VIEWS.NAME_PLACEHOLDER')"
        class="h-7 px-2 mb-0 text-xs border-0 rounded-full w-44 bg-n-alpha-1 text-n-slate-12"
      />
      <Button
        type="submit"
        xs
        :label="t('CRM.VIEWS.SAVE')"
        :disabled="!viewName.trim()"
      />
    </form>
    <Button
      v-else-if="canSave"
      xs
      ghost
      slate
      icon="i-lucide-bookmark-plus"
      :label="t('CRM.VIEWS.SAVE_CURRENT')"
      @click="startNaming"
    />
  </div>
</template>
