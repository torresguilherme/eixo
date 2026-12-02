<script setup>
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import { FINANCE_CATEGORY_KINDS } from 'dashboard/helper/finance/constants';

const props = defineProps({
  category: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();

const form = reactive({
  name: '',
  kind: 'income',
  color: '',
  active: true,
});

const nameError = computed(() =>
  form.name.trim() ? '' : t('FINANCE.CATEGORIES.FORM.REQUIRED_NAME')
);

const kindOptions = computed(() =>
  FINANCE_CATEGORY_KINDS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const resetForm = () => {
  const category = props.category || {};
  form.name = category.name || '';
  form.kind = category.kind || 'income';
  form.color = category.color || '';
  form.active = category.active === undefined ? true : Boolean(category.active);
};

watch(() => props.category, resetForm, { immediate: true });

const handleSubmit = () => {
  if (nameError.value) return;
  emit('submit', {
    payload: {
      name: form.name,
      kind: form.kind,
      color: form.color || null,
      active: form.active,
    },
    id: props.category?.id,
  });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.name"
      :label="t('FINANCE.CATEGORIES.FORM.NAME')"
      :message="nameError"
      :message-type="nameError ? 'error' : 'info'"
      autofocus
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('FINANCE.CATEGORIES.FORM.KIND') }}
        </span>
        <Select
          v-model="form.kind"
          :options="kindOptions"
          :aria-label="t('FINANCE.CATEGORIES.FORM.KIND')"
          class="w-full"
        />
      </label>
      <Input v-model="form.color" :label="t('FINANCE.CATEGORIES.FORM.COLOR')" />
    </div>

    <label class="flex items-center gap-2 cursor-pointer">
      <Switch v-model="form.active" />
      <span class="text-sm text-n-slate-12">
        {{ t('FINANCE.CATEGORIES.FORM.ACTIVE') }}
      </span>
    </label>

    <div class="flex items-center justify-end gap-2">
      <Button
        type="button"
        variant="outline"
        color="slate"
        :label="t('FINANCE.COMMON.CANCEL')"
        @click="emit('cancel')"
      />
      <Button
        type="submit"
        color="blue"
        :label="t('FINANCE.COMMON.SAVE')"
        :is-loading="isSubmitting"
        :disabled="Boolean(nameError)"
      />
    </div>
  </form>
</template>
