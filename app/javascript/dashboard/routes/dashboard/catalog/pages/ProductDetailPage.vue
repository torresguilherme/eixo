<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useAlert } from 'dashboard/composables';
import { useLocale } from 'shared/composables/useLocale';
import { useCatalogProductsStore } from 'dashboard/stores/catalog/products';
import { useCatalogCategoriesStore } from 'dashboard/stores/catalog/categories';
import { useCatalogSuppliersStore } from 'dashboard/stores/catalog/suppliers';
import { useCatalogStockMovementsStore } from 'dashboard/stores/catalog/stockMovements';
import {
  activeLabelKey,
  formatCatalogCurrency,
  formatCatalogDateTime,
} from 'dashboard/helper/catalog/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import DetailsPageLayout from 'dashboard/components-next/DetailsPageLayout.vue';

import ProductTypeBadge from '../components/ProductTypeBadge.vue';
import ProductFormDialog from '../components/ProductFormDialog.vue';
import VariantList from '../components/VariantList.vue';
import VariantFormDialog from '../components/VariantFormDialog.vue';
import StockMovementForm from '../components/StockMovementForm.vue';
import StockMovementList from '../components/StockMovementList.vue';

const route = useRoute();
const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const { isAdmin } = useAdmin();
const { resolvedLocale } = useLocale();

const formatCurrency = value =>
  formatCatalogCurrency(value, undefined, resolvedLocale.value);
const formatDateTime = value =>
  formatCatalogDateTime(value, resolvedLocale.value);

const productsStore = useCatalogProductsStore();
const categoriesStore = useCatalogCategoriesStore();
const suppliersStore = useCatalogSuppliersStore();
const movementsStore = useCatalogStockMovementsStore();

const productFormRef = ref(null);
const variantFormRef = ref(null);
const movementPanelRef = ref(null);
const activeTab = ref('details');

const productId = computed(() => Number(route.params.productId));
const product = computed(() => productsStore.getProductById(productId.value));
const uiFlags = computed(() => productsStore.getUIFlags);
const isLoading = computed(() => uiFlags.value.fetchingItem && !product.value);
const isSubmitting = computed(() => uiFlags.value.updatingItem);
const isVariantSubmitting = computed(() => uiFlags.value.savingVariant);
const isVariantDeleting = computed(() => uiFlags.value.deletingVariant);

const movements = computed(() => movementsStore.getMovements);
const movementFlags = computed(() => movementsStore.getUIFlags);
const isMovementSubmitting = computed(() => movementFlags.value.creatingItem);
const isLoadingMovements = computed(
  () => movementFlags.value.fetchingList && !movements.value.length
);

const tabs = computed(() => [
  { label: t('CATALOG.DETAIL.TABS.DETAILS'), value: 'details' },
  { label: t('CATALOG.DETAIL.TABS.VARIANTS'), value: 'variants' },
  { label: t('CATALOG.DETAIL.TABS.COMPONENTS'), value: 'components' },
  { label: t('CATALOG.DETAIL.TABS.STOCK'), value: 'stock' },
]);

const fields = computed(() => {
  const item = product.value;
  if (!item) return [];
  return [
    { label: t('CATALOG.DETAIL.FIELDS.SKU'), value: item.sku || '—' },
    { label: t('CATALOG.DETAIL.FIELDS.UNIT'), value: item.unit || '—' },
    {
      label: t('CATALOG.DETAIL.FIELDS.PRICE'),
      value: formatCurrency(item.price),
      money: true,
    },
    {
      label: t('CATALOG.DETAIL.FIELDS.COST'),
      value: formatCurrency(item.cost),
      money: true,
    },
    {
      label: t('CATALOG.DETAIL.FIELDS.CATEGORY'),
      value: item.catalogCategory?.name || '—',
    },
    {
      label: t('CATALOG.DETAIL.FIELDS.SUPPLIER'),
      value: item.catalogSupplier?.name || '—',
    },
    {
      label: t('CATALOG.DETAIL.FIELDS.TRACK_INVENTORY'),
      value: item.trackInventory
        ? t('CATALOG.COMMON.YES')
        : t('CATALOG.COMMON.NO'),
    },
    {
      label: t('CATALOG.DETAIL.FIELDS.STOCK_QUANTITY'),
      value: item.trackInventory
        ? String(item.stockQuantity ?? 0)
        : t('CATALOG.DETAIL.NOT_TRACKED'),
      money: item.trackInventory,
    },
    {
      label: t('CATALOG.DETAIL.FIELDS.MINIMUM_STOCK'),
      value: String(item.minimumStock ?? 0),
      money: true,
    },
    {
      label: t('CATALOG.DETAIL.FIELDS.AVAILABLE_STOCK'),
      value:
        item.availableStock === null || item.availableStock === undefined
          ? '—'
          : String(item.availableStock),
      money: true,
    },
    {
      label: t('CATALOG.DETAIL.FIELDS.ACTIVE'),
      value: t(activeLabelKey(item.active)),
    },
    {
      label: t('CATALOG.DETAIL.FIELDS.CREATED_AT'),
      value: formatDateTime(item.createdAt),
    },
    {
      label: t('CATALOG.DETAIL.FIELDS.UPDATED_AT'),
      value: formatDateTime(item.updatedAt),
    },
  ];
});

const goBack = () => router.push(accountScopedRoute('catalog_products_index'));

const loadProduct = async ({ silent = false } = {}) => {
  try {
    await productsStore.show(productId.value);
  } catch {
    // Without the product the page shows its own not-found state.
    if (!silent && product.value) useAlert(t('CATALOG.DETAIL.LOAD_ERROR'));
  }
};

const loadMovements = async ({ silent = false } = {}) => {
  try {
    await movementsStore.get(productId.value, { silent });
  } catch (error) {
    if (!silent) useAlert(error.message || t('CATALOG.COMMON.GENERIC_ERROR'));
  }
};

const handleEditProduct = () =>
  productFormRef.value?.open({ product: product.value });

const handleProductSubmit = async payload => {
  try {
    await productsStore.update({ id: product.value.id, ...payload });
    useAlert(t('CATALOG.FORM.UPDATE_SUCCESS'));
    productFormRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('CATALOG.FORM.SAVE_ERROR'));
  }
};

const handleDeleteProduct = async () => {
  try {
    await productsStore.delete(product.value.id);
    useAlert(t('CATALOG.DETAIL.DELETE_SUCCESS'));
    goBack();
  } catch (error) {
    useAlert(error.message || t('CATALOG.DETAIL.DELETE_ERROR'));
  }
};

const handleVariantAdd = () => variantFormRef.value?.open();

const handleVariantEdit = variant => variantFormRef.value?.open({ variant });

const handleVariantSubmit = async payload => {
  try {
    if (payload.id) {
      await productsStore.updateVariant(productId.value, payload.id, payload);
      useAlert(t('CATALOG.VARIANTS.UPDATE_SUCCESS'));
    } else {
      await productsStore.createVariant(productId.value, payload);
      useAlert(t('CATALOG.VARIANTS.CREATE_SUCCESS'));
    }
    variantFormRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('CATALOG.VARIANTS.SAVE_ERROR'));
  }
};

const handleVariantDelete = async variant => {
  try {
    await productsStore.deleteVariant(productId.value, variant.id);
    useAlert(t('CATALOG.VARIANTS.DELETE_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('CATALOG.VARIANTS.DELETE_ERROR'));
  }
};

const handleOpenMovement = () => movementPanelRef.value?.open();

const handleMovementSubmit = async payload => {
  try {
    await movementsStore.create(productId.value, payload);
    useAlert(t('CATALOG.STOCK.CREATE_SUCCESS'));
    movementPanelRef.value?.close();
    // Applying a movement changes the product's computed stock.
    await loadProduct({ silent: true });
  } catch (error) {
    useAlert(error.message || t('CATALOG.STOCK.CREATE_ERROR'));
  }
};

onMounted(async () => {
  try {
    await Promise.all([
      categoriesStore.ensureLoaded(),
      suppliersStore.ensureLoaded(),
    ]);
  } catch (error) {
    useAlert(error.message || t('CATALOG.COMMON.GENERIC_ERROR'));
  }
  await Promise.all([loadProduct(), loadMovements()]);
});

watch(productId, async () => {
  activeTab.value = 'details';
  await Promise.all([loadProduct(), loadMovements()]);
});
</script>

<template>
  <DetailsPageLayout
    v-if="product || isLoading"
    v-model:active-tab="activeTab"
    :back-label="t('CATALOG.DETAIL.BACK')"
    :is-loading="isLoading"
    :tabs="tabs"
    @back="goBack"
  >
    <template #header>
      <div
        v-if="product"
        class="flex flex-wrap items-start justify-between gap-3"
      >
        <div class="flex flex-col min-w-0 gap-2">
          <div class="flex flex-wrap items-center gap-2">
            <h1 class="mb-0 text-xl font-medium truncate text-n-slate-12">
              {{ product.name }}
            </h1>
            <ProductTypeBadge :type="product.productType" />
            <WootLabel
              compact
              :color="product.active ? 'teal' : 'slate'"
              :label="t(activeLabelKey(product.active))"
            />
            <WootLabel
              v-if="product.lowStock"
              compact
              color="ruby"
              :label="t('CATALOG.DETAIL.LOW_STOCK')"
            />
          </div>
          <div
            class="flex flex-wrap items-center gap-4 text-sm text-n-slate-11"
          >
            <span v-if="product.sku">
              {{ t('CATALOG.DETAIL.FIELDS.SKU') }}: {{ product.sku }}
            </span>
            <span class="tabular-nums">
              {{ t('CATALOG.DETAIL.FIELDS.PRICE') }}:
              {{ formatCurrency(product.price) }}
            </span>
            <span class="tabular-nums">
              {{ t('CATALOG.DETAIL.FIELDS.COST') }}:
              {{ formatCurrency(product.cost) }}
            </span>
            <span v-if="product.trackInventory" class="tabular-nums">
              {{ t('CATALOG.DETAIL.FIELDS.STOCK_QUANTITY') }}:
              {{ product.stockQuantity }}
            </span>
            <span v-else>{{ t('CATALOG.DETAIL.NOT_TRACKED') }}</span>
          </div>
        </div>
      </div>
    </template>

    <template #actions>
      <Button
        v-if="product && isAdmin"
        color="blue"
        size="sm"
        icon="i-lucide-pencil"
        :label="t('CATALOG.DETAIL.EDIT')"
        @click="handleEditProduct"
      />
      <ConfirmButton
        v-if="product && isAdmin"
        variant="outline"
        color="slate"
        confirm-color="ruby"
        size="sm"
        icon="i-lucide-trash-2"
        :confirm-label="t('CATALOG.DETAIL.DELETE')"
        :label="t('CATALOG.DETAIL.DELETE')"
        @click="handleDeleteProduct"
      />
    </template>

    <template v-if="product">
      <section
        v-show="activeTab === 'details'"
        class="p-6 border rounded-lg border-n-weak bg-n-solid-1"
      >
        <p
          v-if="product.description"
          class="mb-4 text-sm whitespace-pre-line text-n-slate-11"
        >
          {{ product.description }}
        </p>
        <dl
          class="grid grid-cols-1 gap-x-8 gap-y-4 sm:grid-cols-2 lg:grid-cols-3"
        >
          <div
            v-for="field in fields"
            :key="field.label"
            class="flex flex-col gap-1"
          >
            <dt class="text-xs text-n-slate-11">{{ field.label }}</dt>
            <dd
              class="mb-0 text-sm break-words text-n-slate-12"
              :class="{ 'tabular-nums': field.money }"
            >
              {{ field.value }}
            </dd>
          </div>
        </dl>
      </section>

      <VariantList
        v-show="activeTab === 'variants'"
        :variants="product.variants"
        :is-loading="isLoading"
        :is-deleting="isVariantDeleting"
        :can-manage="isAdmin"
        @add="handleVariantAdd"
        @edit="handleVariantEdit"
        @delete="handleVariantDelete"
      />

      <section
        v-show="activeTab === 'components'"
        class="p-6 border rounded-lg border-n-weak bg-n-solid-1"
      >
        <h3 class="mb-4 text-base font-medium text-n-slate-12">
          {{ t('CATALOG.DETAIL.TABS.COMPONENTS') }}
        </h3>

        <p
          v-if="!product.components?.length"
          class="mb-0 text-sm text-n-slate-11"
        >
          {{ t('CATALOG.DETAIL.COMPONENTS.EMPTY') }}
        </p>

        <table v-else class="w-full text-sm border-separate border-spacing-0">
          <thead>
            <tr class="text-start text-n-slate-11">
              <th class="px-4 py-3 font-medium text-start">
                {{ t('CATALOG.DETAIL.COMPONENTS.COLUMNS.NAME') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
                {{ t('CATALOG.DETAIL.COMPONENTS.COLUMNS.SKU') }}
              </th>
              <th class="px-4 py-3 font-medium text-end">
                {{ t('CATALOG.DETAIL.COMPONENTS.COLUMNS.QUANTITY') }}
              </th>
              <th class="px-4 py-3 font-medium text-end">
                {{ t('CATALOG.DETAIL.COMPONENTS.COLUMNS.STOCK') }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="component in product.components" :key="component.id">
              <td class="px-4 py-3 border-t border-n-weak">
                <span class="font-medium text-n-slate-12 line-clamp-1">
                  {{ component.componentProduct?.name || '—' }}
                </span>
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
                <span class="text-n-slate-11">
                  {{ component.componentProduct?.sku || '—' }}
                </span>
              </td>
              <td
                class="px-4 py-3 border-t border-n-weak text-end tabular-nums text-n-slate-12"
              >
                {{ component.quantity }}
              </td>
              <td
                class="px-4 py-3 border-t border-n-weak text-end tabular-nums text-n-slate-11"
              >
                {{ component.componentProduct?.stockQuantity ?? '—' }}
              </td>
            </tr>
          </tbody>
        </table>
      </section>

      <section
        v-show="activeTab === 'stock'"
        class="flex flex-col gap-4 p-6 border rounded-lg border-n-weak bg-n-solid-1"
      >
        <div class="flex flex-wrap items-center justify-between gap-3">
          <h3 class="mb-0 text-base font-medium text-n-slate-12">
            {{ t('CATALOG.STOCK.TITLE') }}
          </h3>
          <Button
            color="blue"
            size="sm"
            icon="i-lucide-plus"
            :label="t('CATALOG.STOCK.REGISTER')"
            @click="handleOpenMovement"
          />
        </div>

        <StockMovementList
          :movements="movements"
          :is-loading="isLoadingMovements"
        />
      </section>
    </template>

    <ProductFormDialog
      ref="productFormRef"
      :categories="categoriesStore.getCategories"
      :suppliers="suppliersStore.getSuppliers"
      :is-submitting="isSubmitting"
      @submit="handleProductSubmit"
    />

    <VariantFormDialog
      ref="variantFormRef"
      :is-submitting="isVariantSubmitting"
      @submit="handleVariantSubmit"
    />

    <SidePanel
      ref="movementPanelRef"
      width="xl"
      :title="t('CATALOG.STOCK.FORM.TITLE')"
    >
      <StockMovementForm
        :product="product"
        :is-submitting="isMovementSubmitting"
        @submit="handleMovementSubmit"
        @cancel="movementPanelRef?.close()"
      />
    </SidePanel>
  </DetailsPageLayout>

  <section
    v-else
    class="flex flex-col items-center justify-center w-full h-full gap-4 bg-n-surface-1"
  >
    <p class="mb-0 text-n-slate-11">{{ t('CATALOG.DETAIL.LOAD_ERROR') }}</p>
    <Button
      variant="faded"
      color="slate"
      :label="t('CATALOG.COMMON.BACK')"
      @click="goBack"
    />
  </section>
</template>
