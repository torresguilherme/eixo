<script setup>
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRevealErrors } from 'dashboard/composables/useRevealErrors';
import Button from 'dashboard/components-next/button/Button.vue';
import Checkbox from 'dashboard/components-next/checkbox/Checkbox.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import {
  DEFAULT_CATALOG_CURRENCY,
  PRODUCT_TYPES,
  PRODUCT_TYPE_OPTIONS,
} from 'dashboard/helper/catalog/constants';

const props = defineProps({
  product: { type: Object, default: null },
  categories: { type: Array, default: () => [] },
  suppliers: { type: Array, default: () => [] },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();
const { reveal, touch, attempt, reset } = useRevealErrors();

const form = reactive({
  name: '',
  sku: '',
  description: '',
  productType: PRODUCT_TYPES.PRODUCT,
  unit: 'un',
  price: '',
  cost: '',
  trackInventory: false,
  stockQuantity: '',
  minimumStock: '',
  active: true,
  catalogCategoryId: '',
  catalogSupplierId: '',
});

const nameError = computed(() =>
  form.name.trim() ? '' : t('CATALOG.FORM.REQUIRED_NAME')
);

const unitError = computed(() =>
  form.unit.trim() ? '' : t('CATALOG.FORM.REQUIRED_UNIT')
);

const typeOptions = computed(() =>
  PRODUCT_TYPE_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const categoryOptions = computed(() =>
  props.categories.map(category => ({
    value: category.id,
    label: category.name,
  }))
);

const supplierOptions = computed(() =>
  props.suppliers.map(supplier => ({
    value: supplier.id,
    label: supplier.name,
  }))
);

const resetForm = () => {
  reset();
  const product = props.product || {};
  form.name = product.name || '';
  form.sku = product.sku || '';
  form.description = product.description || '';
  form.productType = product.productType || PRODUCT_TYPES.PRODUCT;
  form.unit = product.unit || '';
  form.price = product.price ?? '';
  form.cost = product.cost ?? '';
  // The API/DB default is `true`, so a new product starts tracking inventory
  // unless the user opts out.
  form.trackInventory =
    product.trackInventory === undefined
      ? true
      : Boolean(product.trackInventory);
  form.stockQuantity = product.stockQuantity ?? '';
  form.minimumStock = product.minimumStock ?? '';
  form.active = product.active === undefined ? true : Boolean(product.active);
  form.catalogCategoryId = product.catalogCategoryId ?? '';
  form.catalogSupplierId = product.catalogSupplierId ?? '';
};

watch(() => props.product, resetForm, { immediate: true });

const handleSubmit = () => {
  attempt();
  if (nameError.value || unitError.value) return;
  // Include the id when editing so callers route the payload to update.
  emit('submit', { ...form, id: props.product?.id });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.name"
      :label="t('CATALOG.FORM.NAME')"
      :placeholder="t('CATALOG.FORM.NAME_PLACEHOLDER')"
      :message="reveal('name', nameError)"
      :message-type="reveal('name', nameError) ? 'error' : 'info'"
      autofocus
      @blur="touch('name')"
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input
        v-model="form.sku"
        :label="t('CATALOG.FORM.SKU')"
        :placeholder="t('CATALOG.FORM.SKU_PLACEHOLDER')"
      />
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CATALOG.FORM.TYPE') }}
        </span>
        <Select
          v-model="form.productType"
          :options="typeOptions"
          :aria-label="t('CATALOG.FORM.TYPE')"
          class="w-full"
        />
      </label>
    </div>

    <TextArea
      v-model="form.description"
      :label="t('CATALOG.FORM.DESCRIPTION')"
      :max-length="1000"
      show-character-count
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
      <Input
        v-model="form.unit"
        :label="t('CATALOG.FORM.UNIT')"
        :placeholder="t('CATALOG.FORM.UNIT_PLACEHOLDER')"
        :message="reveal('unit', unitError)"
        :message-type="reveal('unit', unitError) ? 'error' : 'info'"
        @blur="touch('unit')"
      />
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CATALOG.FORM.CATEGORY') }}
        </span>
        <Select
          v-model="form.catalogCategoryId"
          :options="categoryOptions"
          :placeholder="t('CATALOG.FORM.CATEGORY')"
          :aria-label="t('CATALOG.FORM.CATEGORY')"
          class="w-full"
        />
      </label>
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CATALOG.FORM.SUPPLIER') }}
        </span>
        <Select
          v-model="form.catalogSupplierId"
          :options="supplierOptions"
          :placeholder="t('CATALOG.FORM.SUPPLIER')"
          :aria-label="t('CATALOG.FORM.SUPPLIER')"
          class="w-full"
        />
      </label>
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <MoneyInput
        v-model="form.price"
        :currency="DEFAULT_CATALOG_CURRENCY"
        :label="t('CATALOG.FORM.PRICE')"
      />
      <MoneyInput
        v-model="form.cost"
        :currency="DEFAULT_CATALOG_CURRENCY"
        :label="t('CATALOG.FORM.COST')"
      />
    </div>

    <div
      class="flex flex-col gap-4 p-4 border rounded-lg border-n-weak bg-n-alpha-1"
    >
      <label class="flex items-center gap-2 cursor-pointer">
        <Checkbox v-model="form.trackInventory" />
        <span class="text-sm text-n-slate-12">
          {{ t('CATALOG.FORM.TRACK_INVENTORY') }}
        </span>
      </label>

      <div
        v-if="form.trackInventory"
        class="grid grid-cols-1 gap-4 sm:grid-cols-2"
      >
        <Input
          v-model="form.stockQuantity"
          type="number"
          min="0"
          :label="t('CATALOG.FORM.STOCK_QUANTITY')"
        />
        <Input
          v-model="form.minimumStock"
          type="number"
          min="0"
          :label="t('CATALOG.FORM.MINIMUM_STOCK')"
        />
      </div>
    </div>

    <label class="flex items-center gap-2 cursor-pointer">
      <Switch v-model="form.active" />
      <span class="text-sm text-n-slate-12">
        {{ t('CATALOG.FORM.ACTIVE') }}
      </span>
    </label>

    <div class="flex items-center justify-end gap-2">
      <Button
        type="button"
        variant="outline"
        color="slate"
        :label="t('CATALOG.COMMON.CANCEL')"
        @click="emit('cancel')"
      />
      <Button
        type="submit"
        color="blue"
        :label="t('CATALOG.FORM.SUBMIT')"
        :is-loading="isSubmitting"
      />
    </div>
  </form>
</template>
