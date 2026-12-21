<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { usePageCommands } from 'dashboard/modules/command-bar/composables/usePageCommands';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import {
  MAX_TABLE_COLUMNS,
  normalizeColumns,
  PRIMARY_COLUMN,
} from 'dashboard/helper/crm/tableColumns';

const props = defineProps({
  catalog: { type: Array, required: true },
  columns: { type: Array, required: true },
  defaults: { type: Array, required: true },
});
const emit = defineEmits(['save']);
const { t } = useI18n();
const dialog = ref(null);
const draft = ref([]);

const options = computed(() => {
  const rank = new Map(draft.value.map((key, index) => [key, index]));
  return [...props.catalog].sort(
    (a, b) => (rank.get(a.key) ?? rank.size) - (rank.get(b.key) ?? rank.size)
  );
});

const open = () => {
  draft.value = normalizeColumns(props.columns, props.catalog);
  dialog.value.open();
};

usePageCommands(() => [
  {
    id: 'edit_record_columns',
    title: t('CRM.TABLE_COLUMNS.TITLE'),
    icon: 'i-lucide-columns-3',
    run: open,
  },
]);

const move = (key, offset) => {
  const index = draft.value.indexOf(key);
  if (index < 1 || index + offset < 1 || index + offset >= draft.value.length)
    return;

  const ordered = [...draft.value];
  ordered.splice(index, 1);
  ordered.splice(index + offset, 0, key);
  draft.value = ordered;
};

const save = () => {
  emit('save', draft.value);
  dialog.value.close();
};
</script>

<template>
  <Button
    variant="ghost"
    color="slate"
    size="sm"
    icon="i-lucide-columns-3"
    :label="t('CRM.TABLE_COLUMNS.TITLE')"
    @click="open"
  />
  <Dialog
    ref="dialog"
    width="sm"
    overflow-y-auto
    :title="t('CRM.TABLE_COLUMNS.TITLE')"
    :confirm-button-label="t('CRM.VIEWS.SAVE')"
    @confirm="save"
  >
    <ul class="m-0 p-0 list-none divide-y divide-n-weak">
      <li
        v-for="column in options"
        :key="column.key"
        class="flex items-center justify-between min-h-10 gap-2"
      >
        <label
          class="inline-flex items-center w-full min-w-0 gap-2 text-sm text-n-slate-12"
        >
          <input
            v-model="draft"
            type="checkbox"
            :value="column.key"
            :disabled="
              column.key === PRIMARY_COLUMN ||
              (draft.length >= MAX_TABLE_COLUMNS && !draft.includes(column.key))
            "
          />
          <span class="truncate">{{ column.label }}</span>
        </label>
        <div
          v-if="column.key !== PRIMARY_COLUMN && draft.includes(column.key)"
          class="flex shrink-0 gap-1"
        >
          <Button
            type="button"
            variant="ghost"
            color="slate"
            size="sm"
            icon="i-lucide-arrow-up"
            :aria-label="t('CRM.TABLE_COLUMNS.MOVE_UP', { name: column.label })"
            :disabled="draft.indexOf(column.key) <= 1"
            @click="move(column.key, -1)"
          />
          <Button
            type="button"
            variant="ghost"
            color="slate"
            size="sm"
            icon="i-lucide-arrow-down"
            :aria-label="
              t('CRM.TABLE_COLUMNS.MOVE_DOWN', { name: column.label })
            "
            :disabled="draft.indexOf(column.key) >= draft.length - 1"
            @click="move(column.key, 1)"
          />
        </div>
      </li>
    </ul>
    <Button
      type="button"
      variant="ghost"
      color="slate"
      size="sm"
      icon="i-lucide-rotate-ccw"
      :label="t('CRM.TABLE_COLUMNS.RESET')"
      class="mt-3"
      @click="draft = normalizeColumns(defaults, catalog)"
    />
  </Dialog>
</template>
