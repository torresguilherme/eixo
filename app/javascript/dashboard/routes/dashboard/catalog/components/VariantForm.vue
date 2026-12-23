<script setup>
import { DEFAULT_CATALOG_CURRENCY } from 'dashboard/helper/catalog/constants';
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRevealErrors } from 'dashboard/composables/useRevealErrors';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';

const props = defineProps({
  variant: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();
const { reveal, touch, attempt, reset } = useRevealErrors();

const form = reactive({
  name: '',
  sku: '',
  price: '',
  cost: '',
  stockQuantity: '',
  position: 0,
  active: true,
});

const nameError = computed(() =>
  form.name.trim() ? '' : t('CATALOG.VARIANTS.FORM.REQUIRED_NAME')
);

const resetForm = () => {
  reset();
  const variant = props.variant || {};
  form.name = variant.name || '';
  form.sku = variant.sku || '';
  form.price = variant.price ?? '';
  form.cost = variant.cost ?? '';
  form.stockQuantity = variant.stockQuantity ?? '';
  form.position = variant.position ?? 0;
  form.active = variant.active === undefined ? true : Boolean(variant.active);
};

watch(() => props.variant, resetForm, { immediate: true });

const handleSubmit = () => {
  attempt();
  if (nameError.value) return;
  emit('submit', { ...form, id: props.variant?.id });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.name"
      :label="t('CATALOG.VARIANTS.FORM.NAME')"
      :placeholder="t('CATALOG.VARIANTS.FORM.NAME_PLACEHOLDER')"
      :message="reveal('name', nameError)"
      :message-type="reveal('name', nameError) ? 'error' : 'info'"
      autofocus
      @blur="touch('name')"
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input v-model="form.sku" :label="t('CATALOG.VARIANTS.FORM.SKU')" />
      <Input
        v-model="form.position"
        type="number"
        min="0"
        :label="t('CATALOG.VARIANTS.FORM.POSITION')"
      />
    </div>

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
      <MoneyInput
        v-model="form.price"
        :currency="DEFAULT_CATALOG_CURRENCY"
        :label="t('CATALOG.VARIANTS.FORM.PRICE')"
      />
      <MoneyInput
        v-model="form.cost"
        :currency="DEFAULT_CATALOG_CURRENCY"
        :label="t('CATALOG.VARIANTS.FORM.COST')"
      />
      <Input
        v-model="form.stockQuantity"
        type="number"
        min="0"
        :label="t('CATALOG.VARIANTS.FORM.STOCK_QUANTITY')"
      />
    </div>

    <label class="flex items-center gap-2 cursor-pointer">
      <Switch v-model="form.active" />
      <span class="text-sm text-n-slate-12">
        {{ t('CATALOG.VARIANTS.FORM.ACTIVE') }}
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
        :label="t('CATALOG.VARIANTS.FORM.SUBMIT')"
        :is-loading="isSubmitting"
      />
    </div>
  </form>
</template>
