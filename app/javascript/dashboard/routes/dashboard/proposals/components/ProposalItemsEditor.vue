<script setup>
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import ComboBox from 'dashboard/components-next/combobox/ComboBox.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import CatalogProductsAPI from 'dashboard/api/catalog/products';
import {
  formatProposalCurrency,
  itemLineTotal,
} from 'dashboard/helper/proposals/constants';

const props = defineProps({
  discountType: { type: String, default: 'percentage' },
  discountValue: { type: [Number, String], default: '' },
  currency: { type: String, default: 'BRL' },
});

// The parent owns the item list; edits mutate the shared array in place.
const items = defineModel({ type: Array, default: () => [] });

const { t } = useI18n();

const productOptions = ref([]);
const productPriceById = ref(new Map());

// `removed` marks a persisted row for server-side deletion on save; new rows
// are dropped before they ever reach the API.
const visibleItems = computed(() => items.value.filter(item => !item.removed));

const subtotal = computed(() =>
  visibleItems.value.reduce((sum, item) => sum + itemLineTotal(item), 0)
);

const discountAmount = computed(() => {
  const value = Number(props.discountValue) || 0;
  if (props.discountType === 'percentage') {
    // Mirror the backend clamp so the preview never exceeds the subtotal.
    return Math.max(
      Math.min((subtotal.value * value) / 100, subtotal.value),
      0
    );
  }
  return Math.max(Math.min(value, subtotal.value), 0);
});

const total = computed(() =>
  Math.max(subtotal.value - discountAmount.value, 0)
);

const lineTotal = item => itemLineTotal(item);

const fetchProducts = async () => {
  try {
    const { data } = await CatalogProductsAPI.get({});
    const products = data.payload || [];
    productOptions.value = products.map(product => ({
      value: product.id,
      label: product.name,
    }));
    productPriceById.value = new Map(
      products.map(product => [product.id, product.price])
    );
  } catch {
    // The catalog is optional; without it rows are typed manually.
    productOptions.value = [];
  }
};

// The picker names the catalog product actually chosen, never the free text
// typed in the item name.
const productLabel = item => {
  if (!item.catalogProductId) return '';
  const option = productOptions.value.find(
    product => product.value === item.catalogProductId
  );
  return option?.label || item.name;
};

const handleProductChange = (item, value) => {
  item.catalogProductId = value;
  if (!value) return;
  const product = productOptions.value.find(option => option.value === value);
  if (product && !item.name) item.name = product.label;
  const price = productPriceById.value.get(value);
  if (price !== undefined && price !== null && !item.unitPrice) {
    item.unitPrice = price;
  }
};

const addItem = () => {
  items.value = [
    ...items.value,
    {
      catalogProductId: '',
      name: '',
      description: '',
      quantity: 1,
      unitPrice: '',
      discount: '',
      removed: false,
    },
  ];
};

const removeItem = item => {
  if (item.id) {
    item.removed = true;
    items.value = [...items.value];
    return;
  }
  items.value = items.value.filter(entry => entry !== item);
};

onMounted(fetchProducts);
</script>

<template>
  <div class="flex flex-col gap-3">
    <div class="flex items-center justify-between">
      <h3 class="mb-0 text-sm font-medium text-n-slate-12">
        {{ t('PROPOSALS.FORM.ITEMS.TITLE') }}
      </h3>
      <Button
        type="button"
        variant="outline"
        color="slate"
        size="xs"
        icon="i-lucide-plus"
        :label="t('PROPOSALS.FORM.ITEMS.ADD')"
        @click="addItem"
      />
    </div>

    <p v-if="!visibleItems.length" class="mb-0 text-sm text-n-slate-11">
      {{ t('PROPOSALS.FORM.ITEMS.EMPTY') }}
    </p>

    <div
      v-for="(item, index) in visibleItems"
      :key="item.id || `new-${index}`"
      class="flex flex-col gap-3 p-3 border rounded-lg border-n-weak bg-n-solid-1"
    >
      <div class="grid grid-cols-1 gap-3 sm:grid-cols-2">
        <ComboBox
          :model-value="item.catalogProductId"
          :options="productOptions"
          :placeholder="t('PROPOSALS.FORM.ITEMS.PRODUCT')"
          :display-label="productLabel(item)"
          @update:model-value="value => handleProductChange(item, value)"
        />
        <Input
          v-model="item.name"
          :label="t('PROPOSALS.FORM.ITEMS.NAME')"
          :placeholder="t('PROPOSALS.FORM.ITEMS.NAME_PLACEHOLDER')"
        />
      </div>

      <Input
        v-model="item.description"
        :label="t('PROPOSALS.FORM.ITEMS.DESCRIPTION')"
      />

      <div class="grid grid-cols-2 gap-3 sm:grid-cols-4">
        <Input
          v-model="item.quantity"
          type="number"
          min="0"
          :label="t('PROPOSALS.FORM.ITEMS.QUANTITY')"
        />
        <MoneyInput
          v-model="item.unitPrice"
          :currency="currency"
          :label="t('PROPOSALS.FORM.ITEMS.UNIT_PRICE')"
        />
        <MoneyInput
          v-model="item.discount"
          :currency="currency"
          :label="t('PROPOSALS.FORM.ITEMS.DISCOUNT')"
        />
        <div class="flex flex-col justify-end gap-1">
          <span class="text-xs text-n-slate-11">
            {{ t('PROPOSALS.FORM.ITEMS.TOTAL') }}
          </span>
          <span class="tabular-nums text-n-slate-12">
            {{ formatProposalCurrency(lineTotal(item), currency) }}
          </span>
        </div>
      </div>

      <div class="flex justify-end">
        <Button
          type="button"
          variant="ghost"
          color="ruby"
          size="xs"
          icon="i-lucide-trash-2"
          :aria-label="t('PROPOSALS.FORM.ITEMS.REMOVE')"
          @click="removeItem(item)"
        />
      </div>
    </div>

    <div
      v-if="visibleItems.length"
      class="flex flex-col gap-1 p-4 ms-auto w-full max-w-xs border rounded-lg border-n-weak bg-n-solid-1"
    >
      <div class="flex items-center justify-between text-sm">
        <span class="text-n-slate-11">
          {{ t('PROPOSALS.FORM.ITEMS.SUBTOTAL') }}
        </span>
        <span class="tabular-nums text-n-slate-12">
          {{ formatProposalCurrency(subtotal, currency) }}
        </span>
      </div>
      <div class="flex items-center justify-between text-sm">
        <span class="text-n-slate-11">
          {{ t('PROPOSALS.FORM.ITEMS.DISCOUNT_TOTAL') }}
        </span>
        <span class="tabular-nums text-n-slate-12">
          {{ formatProposalCurrency(discountAmount, currency) }}
        </span>
      </div>
      <div
        class="flex items-center justify-between pt-2 mt-1 text-base font-medium border-t border-n-weak"
      >
        <span class="text-n-slate-12">
          {{ t('PROPOSALS.FORM.ITEMS.GRAND_TOTAL') }}
        </span>
        <span class="tabular-nums text-n-slate-12">
          {{ formatProposalCurrency(total, currency) }}
        </span>
      </div>
    </div>
  </div>
</template>
