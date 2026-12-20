<script setup>
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRevealErrors } from 'dashboard/composables/useRevealErrors';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';

const props = defineProps({
  supplier: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();
const { reveal, touch, attempt, reset } = useRevealErrors();

const form = reactive({
  name: '',
  document: '',
  email: '',
  phone: '',
  notes: '',
  active: true,
});

const nameError = computed(() =>
  form.name.trim() ? '' : t('CATALOG.SUPPLIERS.FORM.REQUIRED_NAME')
);

const resetForm = () => {
  reset();
  const supplier = props.supplier || {};
  form.name = supplier.name || '';
  form.document = supplier.document || '';
  form.email = supplier.email || '';
  form.phone = supplier.phone || '';
  form.notes = supplier.notes || '';
  form.active = supplier.active === undefined ? true : Boolean(supplier.active);
};

watch(() => props.supplier, resetForm, { immediate: true });

const handleSubmit = () => {
  attempt();
  if (nameError.value) return;
  emit('submit', { ...form, id: props.supplier?.id });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.name"
      :label="t('CATALOG.SUPPLIERS.FORM.NAME')"
      :placeholder="t('CATALOG.SUPPLIERS.FORM.NAME_PLACEHOLDER')"
      :message="reveal('name', nameError)"
      :message-type="reveal('name', nameError) ? 'error' : 'info'"
      autofocus
      @blur="touch('name')"
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input
        v-model="form.document"
        :label="t('CATALOG.SUPPLIERS.FORM.DOCUMENT')"
      />
      <Input v-model="form.phone" :label="t('CATALOG.SUPPLIERS.FORM.PHONE')" />
    </div>

    <Input
      v-model="form.email"
      type="email"
      :label="t('CATALOG.SUPPLIERS.FORM.EMAIL')"
    />

    <TextArea
      v-model="form.notes"
      :label="t('CATALOG.SUPPLIERS.FORM.NOTES')"
      :max-length="500"
      show-character-count
    />

    <label class="flex items-center gap-2 cursor-pointer">
      <Switch v-model="form.active" />
      <span class="text-sm text-n-slate-12">
        {{ t('CATALOG.SUPPLIERS.FORM.ACTIVE') }}
      </span>
    </label>

    <div
      class="flex flex-wrap items-center justify-end gap-2 border-t border-n-weak pt-4"
    >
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
        :label="t('CATALOG.SUPPLIERS.FORM.SUBMIT')"
        :is-loading="isSubmitting"
      />
    </div>
  </form>
</template>
