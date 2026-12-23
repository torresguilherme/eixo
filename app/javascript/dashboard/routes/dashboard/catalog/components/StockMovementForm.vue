<script setup>
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import {
  DEFAULT_CATALOG_CURRENCY,
  MOVEMENT_TYPES,
  MOVEMENT_TYPE_OPTIONS,
} from 'dashboard/helper/catalog/constants';

const props = defineProps({
  product: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();

const form = reactive({
  catalogProductVariantId: '',
  movementType: MOVEMENT_TYPES.ENTRY,
  quantity: '',
  unitCost: '',
  reason: '',
  reference: '',
});

const typeOptions = computed(() =>
  MOVEMENT_TYPE_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const variantOptions = computed(() => [
  { value: '', label: t('CATALOG.STOCK.FORM.NO_VARIANT') },
  ...(props.product?.variants || []).map(variant => ({
    value: variant.id,
    label: variant.name,
  })),
]);

const quantityError = computed(() => {
  if (form.quantity === '' || form.quantity === null) {
    return t('CATALOG.STOCK.FORM.REQUIRED_QUANTITY');
  }
  const quantity = Number(form.quantity);
  if (Number.isNaN(quantity) || quantity <= 0) {
    return t('CATALOG.STOCK.FORM.POSITIVE_QUANTITY');
  }
  return '';
});

const resetForm = () => {
  form.catalogProductVariantId = '';
  form.movementType = MOVEMENT_TYPES.ENTRY;
  form.quantity = '';
  form.unitCost = '';
  form.reason = '';
  form.reference = '';
};

watch(() => props.product, resetForm, { immediate: true });

const handleSubmit = () => {
  if (quantityError.value) return;
  emit('submit', { ...form });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <label class="flex flex-col gap-1">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('CATALOG.STOCK.FORM.TYPE') }}
      </span>
      <Select
        v-model="form.movementType"
        :options="typeOptions"
        :aria-label="t('CATALOG.STOCK.FORM.TYPE')"
        class="w-full"
      />
    </label>

    <label class="flex flex-col gap-1">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('CATALOG.STOCK.FORM.VARIANT') }}
      </span>
      <Select
        v-model="form.catalogProductVariantId"
        :options="variantOptions"
        :aria-label="t('CATALOG.STOCK.FORM.VARIANT')"
        class="w-full"
      />
    </label>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input
        v-model="form.quantity"
        type="number"
        :label="t('CATALOG.STOCK.FORM.QUANTITY')"
        :message="quantityError"
        :message-type="quantityError ? 'error' : 'info'"
      />
      <MoneyInput
        v-model="form.unitCost"
        :currency="DEFAULT_CATALOG_CURRENCY"
        :label="t('CATALOG.STOCK.FORM.UNIT_COST')"
      />
    </div>

    <Input v-model="form.reason" :label="t('CATALOG.STOCK.FORM.REASON')" />
    <Input
      v-model="form.reference"
      :label="t('CATALOG.STOCK.FORM.REFERENCE')"
    />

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
        :label="t('CATALOG.STOCK.FORM.SUBMIT')"
        :is-loading="isSubmitting"
        :disabled="Boolean(quantityError)"
      />
    </div>
  </form>
</template>
