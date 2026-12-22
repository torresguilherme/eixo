<script setup>
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRevealErrors } from 'dashboard/composables/useRevealErrors';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';

const props = defineProps({
  category: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();
const { reveal, touch, attempt, reset } = useRevealErrors();

const form = reactive({
  name: '',
  description: '',
  position: 0,
  active: true,
});

const nameError = computed(() =>
  form.name.trim() ? '' : t('CATALOG.CATEGORIES.FORM.REQUIRED_NAME')
);

const resetForm = () => {
  reset();
  const category = props.category || {};
  form.name = category.name || '';
  form.description = category.description || '';
  form.position = category.position ?? 0;
  form.active = category.active === undefined ? true : Boolean(category.active);
};

watch(() => props.category, resetForm, { immediate: true });

const handleSubmit = () => {
  attempt();
  if (nameError.value) return;
  emit('submit', { ...form, id: props.category?.id });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.name"
      :label="t('CATALOG.CATEGORIES.FORM.NAME')"
      :placeholder="t('CATALOG.CATEGORIES.FORM.NAME_PLACEHOLDER')"
      :message="reveal('name', nameError)"
      :message-type="reveal('name', nameError) ? 'error' : 'info'"
      autofocus
      @blur="touch('name')"
    />

    <TextArea
      v-model="form.description"
      :label="t('CATALOG.CATEGORIES.FORM.DESCRIPTION')"
      :max-length="500"
      show-character-count
    />

    <Input
      v-model="form.position"
      type="number"
      min="0"
      :label="t('CATALOG.CATEGORIES.FORM.POSITION')"
    />

    <label class="flex items-center gap-2 cursor-pointer">
      <Switch v-model="form.active" />
      <span class="text-sm text-n-slate-12">
        {{ t('CATALOG.CATEGORIES.FORM.ACTIVE') }}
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
        :label="t('CATALOG.CATEGORIES.FORM.SUBMIT')"
        :is-loading="isSubmitting"
      />
    </div>
  </form>
</template>
