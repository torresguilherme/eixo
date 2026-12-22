import { computed, ref, watch } from 'vue';
import { useMapGetter } from 'dashboard/composables/store';
import { useAccount } from 'dashboard/composables/useAccount';
import { LocalStorage } from 'shared/helpers/localStorage';
import { normalizeColumns } from 'dashboard/helper/crm/tableColumns';

export const useRecordTableColumns = (module, catalog, defaults) => {
  const { accountId } = useAccount();
  const userId = useMapGetter('getCurrentUserID');
  const storageKey = computed(() =>
    userId.value && accountId.value
      ? `crm_table_columns:${userId.value}:${accountId.value}:${module}`
      : ''
  );

  const personalColumns = ref(null);
  const viewColumns = ref(null);

  watch(
    storageKey,
    (key, previousKey) => {
      personalColumns.value = key ? LocalStorage.get(key) : null;
      if (previousKey) viewColumns.value = null;
    },
    { immediate: true }
  );

  const keys = computed(() =>
    normalizeColumns(
      viewColumns.value ?? personalColumns.value ?? defaults,
      catalog.value
    )
  );

  const columns = computed(() => {
    const byKey = new Map(catalog.value.map(column => [column.key, column]));
    return keys.value.map(key => byKey.get(key));
  });
  const isDefault = computed(
    () =>
      defaults.length === keys.value.length &&
      defaults.every((key, index) => key === keys.value[index])
  );

  const applyViewColumns = value => {
    viewColumns.value = Array.isArray(value) ? value : null;
  };

  const savePersonalColumns = value => {
    viewColumns.value = null;
    personalColumns.value = normalizeColumns(value, catalog.value);
    if (storageKey.value)
      LocalStorage.set(storageKey.value, personalColumns.value);
  };

  return { keys, columns, isDefault, applyViewColumns, savePersonalColumns };
};
