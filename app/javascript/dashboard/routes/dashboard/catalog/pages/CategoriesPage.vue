<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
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

import CatalogPageLayout from '../components/CatalogPageLayout.vue';
import CategoryForm from '../components/CategoryForm.vue';

const { t } = useI18n();
const { isAdmin } = useAdmin();

const categoriesStore = useCatalogCategoriesStore();

const panelRef = ref(null);
const category = ref(null);

const categories = computed(() => categoriesStore.getCategories);
const uiFlags = computed(() => categoriesStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !categories.value.length
);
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

onMounted(async () => {
  try {
    await categoriesStore.get();
  } catch (error) {
    useAlert(error.message || t('CATALOG.COMMON.GENERIC_ERROR'));
  }
});
</script>

<template>
  <CatalogPageLayout
    :overline="t('CATALOG.NAV.TITLE')"
    :title="t('CATALOG.CATEGORIES.TITLE')"
    :subtitle="t('CATALOG.CATEGORIES.SUBTITLE')"
  >
    <template #actions>
      <Button
        v-if="isAdmin"
        color="blue"
        icon="i-lucide-plus"
        :label="t('CATALOG.CATEGORIES.NEW')"
        @click="openCreate"
      />
    </template>

    <div v-if="isLoading" class="flex items-center justify-center h-full">
      <Spinner />
    </div>

    <EmptyStateLayout
      v-else-if="!categories.length"
      :title="t('CATALOG.CATEGORIES.EMPTY')"
      :subtitle="t('CATALOG.CATEGORIES.EMPTY_SUBTITLE')"
      :show-backdrop="false"
    >
      <template #actions>
        <Button
          v-if="isAdmin"
          color="blue"
          :label="t('CATALOG.CATEGORIES.NEW')"
          @click="openCreate"
        />
      </template>
    </EmptyStateLayout>

    <table v-else class="w-full text-sm border-separate border-spacing-0">
      <thead class="sticky top-0 z-[1] bg-n-surface-1">
        <tr class="text-start text-n-slate-11">
          <th class="px-6 py-3 font-medium text-start">
            {{ t('CATALOG.CATEGORIES.COLUMNS.NAME') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
            {{ t('CATALOG.CATEGORIES.COLUMNS.DESCRIPTION') }}
          </th>
          <th class="px-4 py-3 font-medium text-end">
            {{ t('CATALOG.CATEGORIES.COLUMNS.POSITION') }}
          </th>
          <th class="px-4 py-3 font-medium text-end">
            {{ t('CATALOG.CATEGORIES.COLUMNS.PRODUCTS') }}
          </th>
          <th class="px-4 py-3 font-medium text-start">
            {{ t('CATALOG.CATEGORIES.COLUMNS.ACTIVE') }}
          </th>
          <th v-if="isAdmin" class="w-24 px-4 py-3" />
        </tr>
      </thead>
      <tbody>
        <tr v-for="row in categories" :key="row.id" class="group">
          <td class="px-6 py-3 border-t border-n-weak">
            <span class="font-medium text-n-slate-12 line-clamp-1">
              {{ row.name }}
            </span>
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
            <span class="text-n-slate-11 line-clamp-1">
              {{ row.description || '—' }}
            </span>
          </td>
          <td
            class="px-4 py-3 border-t border-n-weak text-end tabular-nums text-n-slate-11"
          >
            {{ row.position }}
          </td>
          <td
            class="px-4 py-3 border-t border-n-weak text-end tabular-nums text-n-slate-11"
          >
            {{ row.catalogProductsCount }}
          </td>
          <td class="px-4 py-3 border-t border-n-weak">
            <WootLabel
              compact
              :color="row.active ? 'teal' : 'slate'"
              :label="t(activeLabelKey(row.active))"
            />
          </td>
          <td v-if="isAdmin" class="px-4 py-3 border-t border-n-weak">
            <div class="flex items-center justify-end gap-1">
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
            </div>
          </td>
        </tr>
      </tbody>
    </table>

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
  </CatalogPageLayout>
</template>
