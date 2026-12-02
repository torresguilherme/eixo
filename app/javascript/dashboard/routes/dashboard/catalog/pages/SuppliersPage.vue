<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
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

import CatalogPageLayout from '../components/CatalogPageLayout.vue';
import SupplierForm from '../components/SupplierForm.vue';

const { t } = useI18n();
const { isAdmin } = useAdmin();

const suppliersStore = useCatalogSuppliersStore();

const panelRef = ref(null);
const supplier = ref(null);

const suppliers = computed(() => suppliersStore.getSuppliers);
const uiFlags = computed(() => suppliersStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !suppliers.value.length
);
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

onMounted(async () => {
  try {
    await suppliersStore.get();
  } catch (error) {
    useAlert(error.message || t('CATALOG.COMMON.GENERIC_ERROR'));
  }
});
</script>

<template>
  <CatalogPageLayout
    :overline="t('CATALOG.NAV.TITLE')"
    :title="t('CATALOG.SUPPLIERS.TITLE')"
    :subtitle="t('CATALOG.SUPPLIERS.SUBTITLE')"
  >
    <template #actions>
      <Button
        v-if="isAdmin"
        color="blue"
        icon="i-lucide-plus"
        :label="t('CATALOG.SUPPLIERS.NEW')"
        @click="openCreate"
      />
    </template>

    <div v-if="isLoading" class="flex items-center justify-center h-full">
      <Spinner />
    </div>

    <EmptyStateLayout
      v-else-if="!suppliers.length"
      :title="t('CATALOG.SUPPLIERS.EMPTY')"
      :subtitle="t('CATALOG.SUPPLIERS.EMPTY_SUBTITLE')"
      :show-backdrop="false"
    >
      <template #actions>
        <Button
          v-if="isAdmin"
          color="blue"
          :label="t('CATALOG.SUPPLIERS.NEW')"
          @click="openCreate"
        />
      </template>
    </EmptyStateLayout>

    <table v-else class="w-full text-sm border-separate border-spacing-0">
      <thead class="sticky top-0 z-[1] bg-n-surface-1">
        <tr class="text-start text-n-slate-11">
          <th class="px-6 py-3 font-medium text-start">
            {{ t('CATALOG.SUPPLIERS.COLUMNS.NAME') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
            {{ t('CATALOG.SUPPLIERS.COLUMNS.DOCUMENT') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
            {{ t('CATALOG.SUPPLIERS.COLUMNS.EMAIL') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
            {{ t('CATALOG.SUPPLIERS.COLUMNS.PHONE') }}
          </th>
          <th class="px-4 py-3 font-medium text-end">
            {{ t('CATALOG.SUPPLIERS.COLUMNS.PRODUCTS') }}
          </th>
          <th class="px-4 py-3 font-medium text-start">
            {{ t('CATALOG.SUPPLIERS.COLUMNS.ACTIVE') }}
          </th>
          <th v-if="isAdmin" class="w-24 px-4 py-3" />
        </tr>
      </thead>
      <tbody>
        <tr v-for="row in suppliers" :key="row.id" class="group">
          <td class="px-6 py-3 border-t border-n-weak">
            <span class="font-medium text-n-slate-12 line-clamp-1">
              {{ row.name }}
            </span>
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
            <span class="text-n-slate-11">{{ row.document || '—' }}</span>
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
            <span class="text-n-slate-11 line-clamp-1">
              {{ row.email || '—' }}
            </span>
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
            <span class="text-n-slate-11">{{ row.phone || '—' }}</span>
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
  </CatalogPageLayout>
</template>
