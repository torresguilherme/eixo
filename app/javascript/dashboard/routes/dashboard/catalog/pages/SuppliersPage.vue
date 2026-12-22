<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useListLoad } from 'dashboard/composables/useListLoad';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useCatalogSuppliersStore } from 'dashboard/stores/catalog/suppliers';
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
import SupplierForm from '../components/SupplierForm.vue';

const { t, locale } = useI18n();
const { isPending, loadError, load } = useListLoad();
const { isAdmin } = useAdmin();

const suppliersStore = useCatalogSuppliersStore();

const panelRef = ref(null);
const supplier = ref(null);

const suppliers = computed(() => suppliersStore.getSuppliers);
const uiFlags = computed(() => suppliersStore.getUIFlags);
const search = ref('');
const hasSearch = computed(() => !!search.value.trim());
const visibleRecords = computed(() => {
  const searchLocale = locale.value.replace('_', '-');
  const query = search.value.trim().toLocaleLowerCase(searchLocale);
  return suppliers.value.filter(record =>
    record.name.toLocaleLowerCase(searchLocale).includes(query)
  );
});
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const openCreate = () => {
  supplier.value = null;
  panelRef.value?.open();
};

const openEdit = supplierToEdit => {
  supplier.value = supplierToEdit;
  panelRef.value?.open();
};

const closePanel = () => panelRef.value?.close();

const handleSubmit = async form => {
  try {
    if (form.id) {
      await suppliersStore.update({ id: form.id, ...form });
      useAlert(t('CATALOG.SUPPLIERS.UPDATE_SUCCESS'));
    } else {
      await suppliersStore.create(form);
      useAlert(t('CATALOG.SUPPLIERS.CREATE_SUCCESS'));
    }
    closePanel();
  } catch (error) {
    useAlert(error.message || t('CATALOG.SUPPLIERS.SAVE_ERROR'));
  }
};

const handleDelete = async supplierToDelete => {
  try {
    await suppliersStore.delete(supplierToDelete.id);
    useAlert(t('CATALOG.SUPPLIERS.DELETE_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('CATALOG.SUPPLIERS.DELETE_ERROR'));
  }
};

const fetchRecords = () => load(() => suppliersStore.get());
onMounted(fetchRecords);
</script>

<template>
  <ModulePageLayout
    :title="t('CATALOG.SUPPLIERS.TITLE')"
    :subtitle="t('CATALOG.SUPPLIERS.SUBTITLE')"
  >
    <template #actions>
      <Button
        v-if="isAdmin"
        size="sm"
        color="blue"
        icon="i-lucide-plus"
        :label="t('CATALOG.SUPPLIERS.NEW')"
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
          : t('CATALOG.SUPPLIERS.EMPTY')
      "
      :subtitle="
        hasSearch
          ? t('GENERAL.EMPTY_FILTERED.SUBTITLE')
          : t('CATALOG.SUPPLIERS.EMPTY_SUBTITLE')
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
          :label="t('CATALOG.SUPPLIERS.NEW')"
          @click="openCreate"
        />
      </template>
    </EmptyStateLayout>

    <RecordTable v-else :label="t('CATALOG.SUPPLIERS.TITLE')">
      <thead>
        <tr>
          <th class="text-start">
            {{ t('CATALOG.SUPPLIERS.COLUMNS.NAME') }}
          </th>
          <th class="hidden text-start lg:table-cell">
            {{ t('CATALOG.SUPPLIERS.COLUMNS.DOCUMENT') }}
          </th>
          <th class="hidden text-start xl:table-cell">
            {{ t('CATALOG.SUPPLIERS.COLUMNS.EMAIL') }}
          </th>
          <th class="hidden text-start xl:table-cell">
            {{ t('CATALOG.SUPPLIERS.COLUMNS.PHONE') }}
          </th>
          <th class="text-end">
            {{ t('CATALOG.SUPPLIERS.COLUMNS.PRODUCTS') }}
          </th>
          <th class="text-start">
            {{ t('CATALOG.SUPPLIERS.COLUMNS.ACTIVE') }}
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
            <span class="text-n-slate-11">{{ row.document || '—' }}</span>
          </td>
          <td class="hidden xl:table-cell">
            <span class="text-n-slate-11 line-clamp-1">
              {{ row.email || '—' }}
            </span>
          </td>
          <td class="hidden xl:table-cell">
            <span class="text-n-slate-11">{{ row.phone || '—' }}</span>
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
        supplier?.id
          ? t('CATALOG.SUPPLIERS.FORM.EDIT_TITLE')
          : t('CATALOG.SUPPLIERS.FORM.CREATE_TITLE')
      "
    >
      <SupplierForm
        :supplier="supplier"
        :is-submitting="isSubmitting"
        @submit="handleSubmit"
        @cancel="closePanel"
      />
    </SidePanel>
  </ModulePageLayout>
</template>
