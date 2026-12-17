<script setup>
import {
  computed,
  onBeforeUnmount,
  onMounted,
  reactive,
  ref,
  watch,
} from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useAlert } from 'dashboard/composables';
import { useOpenNewFromQuery } from 'dashboard/composables/useOpenNewFromQuery';
import { useLocale } from 'shared/composables/useLocale';
import { useCatalogProductsStore } from 'dashboard/stores/catalog/products';
import { useCatalogCategoriesStore } from 'dashboard/stores/catalog/categories';
import { useCatalogSuppliersStore } from 'dashboard/stores/catalog/suppliers';
import {
  PRODUCT_TYPE_OPTIONS,
  activeLabelKey,
  formatCatalogCurrency,
} from 'dashboard/helper/catalog/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import ProductTypeBadge from '../components/ProductTypeBadge.vue';
import ProductFormDialog from '../components/ProductFormDialog.vue';

const SEARCH_DEBOUNCE_MS = 300;

const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const { isAdmin } = useAdmin();
const { resolvedLocale } = useLocale();

const formatCurrency = value =>
  formatCatalogCurrency(value, undefined, resolvedLocale.value);

const productsStore = useCatalogProductsStore();
const categoriesStore = useCatalogCategoriesStore();
const suppliersStore = useCatalogSuppliersStore();

const formRef = ref(null);
let searchTimer = null;

const filters = reactive({
  search: '',
  catalogCategoryId: '',
  productType: '',
  active: '',
});

// With a filter on, an empty list means "nothing matches", not "nothing yet".
const hasFilters = computed(() => Object.values(filters).some(Boolean));
const emptySteps = computed(() => [
  t('CATALOG.PRODUCTS.EMPTY_STEP_1'),
  t('CATALOG.PRODUCTS.EMPTY_STEP_2'),
  t('CATALOG.PRODUCTS.EMPTY_STEP_3'),
]);

const products = computed(() => productsStore.getProducts);
const uiFlags = computed(() => productsStore.getUIFlags);
const categories = computed(() => categoriesStore.getCategories);
const suppliers = computed(() => suppliersStore.getSuppliers);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !products.value.length
);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const totalProducts = computed(() => products.value.length);
const lowStockCount = computed(
  () => products.value.filter(product => product.lowStock).length
);
const totalStockValue = computed(() =>
  products.value.reduce((sum, product) => {
    const quantity = Number(product.stockQuantity) || 0;
    const unitCost = Number(product.cost) || 0;
    return sum + quantity * unitCost;
  }, 0)
);

const typeOptions = computed(() => [
  { value: '', label: t('CATALOG.PRODUCTS.FILTERS.TYPE_ALL') },
  ...PRODUCT_TYPE_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  })),
]);

const categoryOptions = computed(() => [
  { value: '', label: t('CATALOG.PRODUCTS.FILTERS.CATEGORY_ALL') },
  ...categories.value.map(category => ({
    value: category.id,
    label: category.name,
  })),
]);

// The products endpoint only narrows to active records; there is no
// inactive-only filter, so the control offers every product or active ones.
const activeOptions = computed(() => [
  { value: '', label: t('CATALOG.PRODUCTS.FILTERS.ACTIVE_ALL') },
  { value: 'true', label: t('CATALOG.PRODUCTS.FILTERS.ACTIVE_YES') },
]);

// Search and filters are applied server side by the products endpoint.
const fetchProducts = async ({ silent = false } = {}) => {
  try {
    await productsStore.get(
      {
        search: filters.search.trim() || undefined,
        catalogCategoryId: filters.catalogCategoryId || undefined,
        productType: filters.productType || undefined,
        active: filters.active === '' ? undefined : filters.active === 'true',
      },
      { silent }
    );
  } catch (error) {
    useAlert(error.message || t('CATALOG.COMMON.GENERIC_ERROR'));
  }
};

const scheduleSearch = () => {
  clearTimeout(searchTimer);
  searchTimer = setTimeout(fetchProducts, SEARCH_DEBOUNCE_MS);
};

const handleClear = () => {
  Object.assign(filters, {
    search: '',
    catalogCategoryId: '',
    productType: '',
    active: '',
  });
  fetchProducts();
};

const handleCreate = () => formRef.value?.open();
const handleEdit = product => formRef.value?.open({ product });

useOpenNewFromQuery(handleCreate);

const handleDelete = async product => {
  try {
    await productsStore.delete(product.id);
    useAlert(t('CATALOG.PRODUCTS.DELETE_SUCCESS'));
    fetchProducts();
  } catch (error) {
    useAlert(error.message || t('CATALOG.PRODUCTS.DELETE_ERROR'));
  }
};

const handleRowClick = product =>
  router.push(
    accountScopedRoute('catalog_product_detail_index', {
      productId: product.id,
    })
  );

const handleSubmit = async payload => {
  try {
    if (payload.id) {
      await productsStore.update({ id: payload.id, ...payload });
      useAlert(t('CATALOG.FORM.UPDATE_SUCCESS'));
    } else {
      await productsStore.create(payload);
      useAlert(t('CATALOG.FORM.CREATE_SUCCESS'));
    }
    formRef.value?.close();
    fetchProducts();
  } catch (error) {
    useAlert(error.message || t('CATALOG.FORM.SAVE_ERROR'));
  }
};

watch(
  () => [filters.catalogCategoryId, filters.productType, filters.active],
  () => fetchProducts()
);

watch(() => filters.search, scheduleSearch);

onBeforeUnmount(() => clearTimeout(searchTimer));

onMounted(async () => {
  try {
    await Promise.all([
      categoriesStore.ensureLoaded(),
      suppliersStore.ensureLoaded(),
    ]);
  } catch (error) {
    useAlert(error.message || t('CATALOG.COMMON.GENERIC_ERROR'));
  }
  await fetchProducts();
});
</script>

<template>
  <ModulePageLayout
    :title="t('CATALOG.PRODUCTS.TITLE')"
    :subtitle="t('CATALOG.PRODUCTS.SUBTITLE')"
  >
    <template #actions>
      <Button
        v-if="isAdmin"
        size="sm"
        color="blue"
        icon="i-lucide-plus"
        :label="t('CATALOG.PRODUCTS.NEW')"
        @click="handleCreate"
      />
    </template>

    <div class="flex flex-col h-full min-h-0">
      <div class="px-6 py-4 border-b border-n-weak">
        <div class="grid grid-cols-1 gap-3 mb-4 sm:grid-cols-3">
          <div
            class="flex flex-col gap-1 p-4 border rounded-lg border-n-weak bg-n-solid-1"
          >
            <span class="text-xs truncate text-n-slate-11">
              {{ t('CATALOG.PRODUCTS.KPI.TOTAL') }}
            </span>
            <span class="text-xl font-medium tabular-nums text-n-slate-12">
              {{ totalProducts }}
            </span>
          </div>
          <div
            class="flex flex-col gap-1 p-4 border rounded-lg border-n-weak bg-n-solid-1"
          >
            <span class="text-xs truncate text-n-slate-11">
              {{ t('CATALOG.PRODUCTS.KPI.LOW_STOCK') }}
            </span>
            <span
              class="text-xl font-medium tabular-nums"
              :class="lowStockCount ? 'text-n-ruby-11' : 'text-n-slate-12'"
            >
              {{ lowStockCount }}
            </span>
          </div>
          <div
            class="flex flex-col gap-1 p-4 border rounded-lg border-n-weak bg-n-solid-1"
          >
            <span class="text-xs truncate text-n-slate-11">
              {{ t('CATALOG.PRODUCTS.KPI.STOCK_VALUE') }}
            </span>
            <span class="text-xl font-medium tabular-nums text-n-slate-12">
              {{ formatCurrency(totalStockValue) }}
            </span>
          </div>
        </div>

        <div class="flex flex-wrap items-end gap-3">
          <div class="flex flex-col gap-1 min-w-[12rem]">
            <Input
              v-model="filters.search"
              type="search"
              size="sm"
              :placeholder="t('CATALOG.PRODUCTS.SEARCH_PLACEHOLDER')"
              :custom-input-class="['!ps-8']"
            >
              <template #prefix>
                <Icon
                  icon="i-lucide-search"
                  class="absolute -translate-y-1/2 text-n-slate-11 size-4 top-1/2 start-2"
                />
              </template>
            </Input>
          </div>

          <Select
            v-model="filters.catalogCategoryId"
            size="sm"
            :options="categoryOptions"
            :aria-label="t('CATALOG.PRODUCTS.FILTERS.CATEGORY')"
          />
          <Select
            v-model="filters.productType"
            size="sm"
            :options="typeOptions"
            :aria-label="t('CATALOG.PRODUCTS.FILTERS.TYPE')"
          />
          <Select
            v-model="filters.active"
            size="sm"
            :options="activeOptions"
            :aria-label="t('CATALOG.PRODUCTS.FILTERS.ACTIVE')"
          />

          <Button
            variant="ghost"
            color="slate"
            size="sm"
            icon="i-lucide-filter-x"
            :label="t('CATALOG.PRODUCTS.FILTERS.CLEAR')"
            @click="handleClear"
          />
        </div>
      </div>

      <div v-if="!isLoading && !products.length" class="flex-1 min-h-0">
        <EmptyStateLayout
          :title="
            hasFilters
              ? t('GENERAL.EMPTY_FILTERED.TITLE')
              : t('CATALOG.PRODUCTS.EMPTY')
          "
          :subtitle="
            hasFilters
              ? t('GENERAL.EMPTY_FILTERED.SUBTITLE')
              : t('CATALOG.PRODUCTS.EMPTY_SUBTITLE')
          "
          :show-backdrop="false"
          :icon="hasFilters ? 'i-lucide-search-x' : 'i-lucide-package'"
          :steps="hasFilters ? [] : emptySteps"
        >
          <template #actions>
            <Button
              v-if="hasFilters"
              variant="faded"
              color="slate"
              icon="i-lucide-filter-x"
              :label="t('GENERAL.EMPTY_FILTERED.CLEAR')"
              @click="handleClear"
            />
            <template v-else>
              <Button
                v-if="isAdmin"
                color="blue"
                :label="t('CATALOG.PRODUCTS.NEW')"
                @click="handleCreate"
              />
            </template>
          </template>
        </EmptyStateLayout>
      </div>

      <div v-else class="relative flex-1 min-h-0 overflow-auto">
        <div
          v-if="isLoading"
          class="absolute inset-0 z-10 flex items-center justify-center bg-n-surface-1"
        >
          <Spinner />
        </div>
        <table class="w-full text-sm border-separate border-spacing-0">
          <thead class="sticky top-0 z-[1] bg-n-surface-1">
            <tr class="text-start text-n-slate-11">
              <th class="px-4 py-3 font-medium text-start">
                {{ t('CATALOG.PRODUCTS.COLUMNS.NAME') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start md:table-cell">
                {{ t('CATALOG.PRODUCTS.COLUMNS.SKU') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
                {{ t('CATALOG.PRODUCTS.COLUMNS.TYPE') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
                {{ t('CATALOG.PRODUCTS.COLUMNS.CATEGORY') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
                {{ t('CATALOG.PRODUCTS.COLUMNS.SUPPLIER') }}
              </th>
              <th class="px-4 py-3 font-medium text-end">
                {{ t('CATALOG.PRODUCTS.COLUMNS.PRICE') }}
              </th>
              <th class="px-4 py-3 font-medium text-end">
                {{ t('CATALOG.PRODUCTS.COLUMNS.STOCK') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
                {{ t('CATALOG.PRODUCTS.COLUMNS.ACTIVE') }}
              </th>
              <th class="w-24 px-4 py-3" />
            </tr>
          </thead>
          <tbody>
            <tr
              v-for="product in products"
              :key="product.id"
              class="cursor-pointer group hover:bg-n-alpha-1"
              @click="handleRowClick(product)"
            >
              <td class="px-4 py-3 border-t border-n-weak">
                <span class="font-medium text-n-slate-12 line-clamp-1">
                  {{ product.name }}
                </span>
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak md:table-cell">
                <span class="text-n-slate-11">{{ product.sku || '—' }}</span>
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
                <ProductTypeBadge :type="product.productType" />
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
                <span class="text-n-slate-11">
                  {{ product.catalogCategory?.name || '—' }}
                </span>
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
                <span class="text-n-slate-11">
                  {{ product.catalogSupplier?.name || '—' }}
                </span>
              </td>
              <td
                class="px-4 py-3 border-t border-n-weak text-end whitespace-nowrap tabular-nums text-n-slate-12"
              >
                {{ formatCurrency(product.price) }}
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <div class="flex items-center justify-end gap-2">
                  <span
                    v-if="product.trackInventory"
                    class="tabular-nums text-n-slate-12"
                  >
                    {{ product.stockQuantity }}
                  </span>
                  <span v-else class="text-n-slate-10">
                    {{ t('CATALOG.PRODUCTS.NOT_TRACKED') }}
                  </span>
                  <WootLabel
                    v-if="product.lowStock"
                    compact
                    color="ruby"
                    :label="t('CATALOG.PRODUCTS.LOW_STOCK')"
                  />
                </div>
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
                <WootLabel
                  compact
                  :color="product.active ? 'teal' : 'slate'"
                  :label="t(activeLabelKey(product.active))"
                />
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <div
                  v-if="isAdmin"
                  class="flex items-center justify-end gap-1 opacity-0 group-hover:opacity-100 focus-within:opacity-100"
                  @click.stop
                >
                  <Button
                    variant="ghost"
                    color="slate"
                    size="xs"
                    icon="i-lucide-pencil"
                    :aria-label="t('CATALOG.COMMON.EDIT')"
                    @click="handleEdit(product)"
                  />
                  <ConfirmButton
                    variant="ghost"
                    color="slate"
                    confirm-color="ruby"
                    size="xs"
                    icon="i-lucide-trash-2"
                    :is-loading="isDeleting"
                    :aria-label="t('CATALOG.COMMON.DELETE')"
                    @click="handleDelete(product)"
                  />
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <ProductFormDialog
      ref="formRef"
      :categories="categories"
      :suppliers="suppliers"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
  </ModulePageLayout>
</template>
