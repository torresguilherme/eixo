<script setup>
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import { TEMPLATE_KIND_OPTIONS } from 'dashboard/helper/proposals/constants';

const props = defineProps({
  template: { type: Object, default: null },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();

const form = reactive({
  name: '',
  kind: 'proposal',
  body: '',
  active: true,
  position: '',
});

const nameError = computed(() =>
  form.name.trim() ? '' : t('PROPOSALS.TEMPLATES.FORM.REQUIRED_NAME')
);

const kindOptions = computed(() =>
  TEMPLATE_KIND_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  }))
);

const resetForm = () => {
  const template = props.template || {};
  form.name = template.name || '';
  form.kind = template.kind || 'proposal';
  form.body = template.body || '';
  form.active = template.active === undefined ? true : Boolean(template.active);
  form.position = template.position ?? '';
};

watch(() => props.template, resetForm, { immediate: true });

const handleSubmit = () => {
  if (nameError.value) return;
  emit('submit', { ...form, id: props.template?.id });
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.name"
      :label="t('PROPOSALS.TEMPLATES.FORM.NAME')"
      :message="nameError"
      :message-type="nameError ? 'error' : 'info'"
      autofocus
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('PROPOSALS.TEMPLATES.FORM.KIND') }}
        </span>
        <Select
          v-model="form.kind"
          :options="kindOptions"
          :aria-label="t('PROPOSALS.TEMPLATES.FORM.KIND')"
          class="w-full"
        />
      </label>
      <Input
        v-model="form.position"
        type="number"
        min="0"
        :label="t('PROPOSALS.TEMPLATES.FORM.POSITION')"
      />
    </div>

    <TextArea
      v-model="form.body"
      :label="t('PROPOSALS.TEMPLATES.FORM.BODY')"
      :max-length="5000"
      show-character-count
      auto-height
      resize
    />

    <label class="flex items-center gap-2 cursor-pointer">
      <Switch v-model="form.active" />
      <span class="text-sm text-n-slate-12">
        {{ t('PROPOSALS.TEMPLATES.FORM.ACTIVE') }}
      </span>
    </label>

    <div class="flex items-center justify-end gap-2">
      <Button
        type="button"
        variant="outline"
        color="slate"
        :label="t('PROPOSALS.COMMON.CANCEL')"
        @click="emit('cancel')"
      />
      <Button
        type="submit"
        color="blue"
        :label="t('PROPOSALS.COMMON.SAVE')"
        :is-loading="isSubmitting"
        :disabled="Boolean(nameError)"
      />
    </div>
  </form>
</template>
