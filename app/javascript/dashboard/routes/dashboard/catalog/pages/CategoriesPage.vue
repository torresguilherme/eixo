<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useListLoad } from 'dashboard/composables/useListLoad';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useCatalogCategoriesStore } from 'dashboard/stores/catalog/categories';
import { activeLabelKey } from 'dashboard/helper/catalog/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import ModuleToolbar from 'dashboard/components-next/page/ModuleToolbar.vue';
import ModuleSearchField from 'dashboard/components-next/page/ModuleSearchField.vue';
import ListLoadError from 'dashboard/components-next/page/ListLoadError.vue';
import RecordTable from 'dashboard/components-next/table/RecordTable.vue';
import RecordTableActions from 'dashboard/components-next/table/RecordTableActions.vue';
import CategoryForm from '../components/CategoryForm.vue';

const { t, locale } = useI18n();
const { isPending, loadError, load } = useListLoad();
const { isAdmin } = useAdmin();

const categoriesStore = useCatalogCategoriesStore();

const panelRef = ref(null);
const category = ref(null);

const categories = computed(() => categoriesStore.getCategories);
const uiFlags = computed(() => categoriesStore.getUIFlags);
const search = ref('');
const hasSearch = computed(() => !!search.value.trim());
const visibleRecords = computed(() => {
  const searchLocale = locale.value.replace('_', '-');
  const query = search.value.trim().toLocaleLowerCase(searchLocale);
  return categories.value.filter(record =>
    record.name.toLocaleLowerCase(searchLocale).includes(query)
  );
});
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const openCreate = () => {
  category.value = null;
  panelRef.value?.open();
};

const openEdit = categoryToEdit => {
  category.value = categoryToEdit;
  panelRef.value?.open();
};

const closePanel = () => panelRef.value?.close();

const handleSubmit = async form => {
  try {
    if (form.id) {
      await categoriesStore.update({ id: form.id, ...form });
      useAlert(t('CATALOG.CATEGORIES.UPDATE_SUCCESS'));
    } else {
      await categoriesStore.create(form);
      useAlert(t('CATALOG.CATEGORIES.CREATE_SUCCESS'));
    }
    closePanel();
  } catch (error) {
    useAlert(error.message || t('CATALOG.CATEGORIES.SAVE_ERROR'));
  }
};

const handleDelete = async categoryToDelete => {
  try {
    await categoriesStore.delete(categoryToDelete.id);
    useAlert(t('CATALOG.CATEGORIES.DELETE_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('CATALOG.CATEGORIES.DELETE_ERROR'));
  }
};

const fetchRecords = () => load(() => categoriesStore.get());
onMounted(fetchRecords);
</script>

<template>
  <ModulePageLayout
    :title="t('CATALOG.CATEGORIES.TITLE')"
    :subtitle="t('CATALOG.CATEGORIES.SUBTITLE')"
  >
    <template #actions>
      <Button
        v-if="isAdmin"
        size="sm"
        color="blue"
        icon="i-lucide-plus"
        :label="t('CATALOG.CATEGORIES.NEW')"
        @click="openCreate"
      />
    </template>

    <ModuleToolbar>
      <ModuleSearchField
        v-model="search"
        :label="t('COMBOBOX.SEARCH_PLACEHOLDER')"
        :placeholder="t('COMBOBOX.SEARCH_PLACEHOLDER')"
        class="w-full sm:w-64"
      />
    </ModuleToolbar>

    <div v-if="isPending" class="flex items-center justify-center h-full">
      <Spinner />
    </div>

    <ListLoadError
      v-else-if="loadError"
      :error="loadError"
      @retry="fetchRecords"
    />

    <EmptyStateLayout
      v-else-if="!visibleRecords.length"
      :title="
        hasSearch
          ? t('GENERAL.EMPTY_FILTERED.TITLE')
          : t('CATALOG.CATEGORIES.EMPTY')
      "
      :subtitle="
        hasSearch
          ? t('GENERAL.EMPTY_FILTERED.SUBTITLE')
          : t('CATALOG.CATEGORIES.EMPTY_SUBTITLE')
      "
      :icon="hasSearch ? 'i-lucide-search-x' : 'i-lucide-folder'"
      :show-backdrop="false"
    >
      <template #actions>
        <Button
          v-if="hasSearch"
          variant="faded"
          color="slate"
          :label="t('GENERAL.EMPTY_FILTERED.CLEAR')"
          @click="search = ''"
        />
        <Button
          v-else-if="isAdmin"
          color="blue"
          :label="t('CATALOG.CATEGORIES.NEW')"
          @click="openCreate"
        />
      </template>
    </EmptyStateLayout>

    <RecordTable v-else :label="t('CATALOG.CATEGORIES.TITLE')">
      <thead>
        <tr>
          <th class="text-start">
            {{ t('CATALOG.CATEGORIES.COLUMNS.NAME') }}
          </th>
          <th class="hidden text-start lg:table-cell">
            {{ t('CATALOG.CATEGORIES.COLUMNS.DESCRIPTION') }}
          </th>
          <th class="text-end">
            {{ t('CATALOG.CATEGORIES.COLUMNS.POSITION') }}
          </th>
          <th class="text-end">
            {{ t('CATALOG.CATEGORIES.COLUMNS.PRODUCTS') }}
          </th>
          <th class="text-start">
            {{ t('CATALOG.CATEGORIES.COLUMNS.ACTIVE') }}
          </th>
          <th v-if="isAdmin" class="w-24" />
        </tr>
      </thead>
      <tbody>
        <tr v-for="row in visibleRecords" :key="row.id">
          <td>
            <span
              class="block min-w-24 break-words font-medium text-n-slate-12"
            >
              {{ row.name }}
            </span>
          </td>
          <td class="hidden lg:table-cell">
            <span class="text-n-slate-11 line-clamp-1">
              {{ row.description || '—' }}
            </span>
          </td>
          <td class="text-end tabular-nums text-n-slate-11">
            {{ row.position }}
          </td>
          <td class="text-end tabular-nums text-n-slate-11">
            {{ row.catalogProductsCount }}
          </td>
          <td>
            <WootLabel
              compact
              :color="row.active ? 'teal' : 'slate'"
              :label="t(activeLabelKey(row.active))"
            />
          </td>
          <td v-if="isAdmin">
            <RecordTableActions>
              <Button
                variant="ghost"
                color="slate"
                size="xs"
                icon="i-lucide-pencil"
                :aria-label="t('CATALOG.COMMON.EDIT')"
                @click="openEdit(row)"
              />
              <ConfirmButton
                variant="ghost"
                color="slate"
                confirm-color="ruby"
                size="xs"
                icon="i-lucide-trash-2"
                :is-loading="isDeleting"
                :aria-label="t('CATALOG.COMMON.DELETE')"
                @click="handleDelete(row)"
              />
            </RecordTableActions>
          </td>
        </tr>
      </tbody>
    </RecordTable>

    <SidePanel
      ref="panelRef"
      width="lg"
      :title="
        category?.id
          ? t('CATALOG.CATEGORIES.FORM.EDIT_TITLE')
          : t('CATALOG.CATEGORIES.FORM.CREATE_TITLE')
      "
    >
      <CategoryForm
        :category="category"
        :is-submitting="isSubmitting"
        @submit="handleSubmit"
        @cancel="closePanel"
      />
    </SidePanel>
  </ModulePageLayout>
</template>
