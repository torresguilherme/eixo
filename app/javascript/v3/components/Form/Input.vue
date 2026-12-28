<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';

import Icon from 'dashboard/components-next/icon/Icon.vue';
import WithLabel from './WithLabel.vue';

const props = defineProps({
  label: {
    type: String,
    required: true,
  },
  type: {
    type: String,
    default: 'text',
  },
  icon: {
    type: String,
    default: '',
  },
  name: {
    type: String,
    required: true,
  },
  hasError: Boolean,
  errorMessage: {
    type: String,
    default: '',
  },
  spacing: {
    type: String,
    default: 'base',
    validator: value => ['base', 'compact'].includes(value),
  },
});

const FIELDS = {
  TEXT: 'text',
  PASSWORD: 'password',
};

defineOptions({
  inheritAttrs: false,
});

const model = defineModel({
  type: [String, Number],
  required: true,
});

const { t } = useI18n();

const isPasswordVisible = ref(false);

const isPasswordField = computed(() => props.type === FIELDS.PASSWORD);

const currentInputType = computed(() => {
  if (isPasswordField.value) {
    return isPasswordVisible.value ? FIELDS.TEXT : FIELDS.PASSWORD;
  }
  return props.type;
});
</script>

<template>
  <WithLabel
    :label="label"
    :icon="icon"
    :name="name"
    :has-error="hasError"
    :error-message="errorMessage"
  >
    <template v-if="$slots.default" #rightOfLabel>
      <slot />
    </template>
    <input
      v-bind="$attrs"
      :id="$attrs.id || name"
      v-model="model"
      :name="name"
      :type="currentInputType"
      :aria-invalid="hasError || undefined"
      :aria-describedby="
        hasError && errorMessage ? `${name}_error` : $attrs['aria-describedby']
      "
      class="auth-input block w-full m-0 border-none rounded-lg bg-n-alpha-black2 appearance-none outline outline-1 -outline-offset-1 focus:outline focus:outline-2 focus:-outline-offset-2 text-n-slate-12 placeholder:text-n-slate-10 text-base motion-safe:transition-colors sm:text-sm"
      :class="{
        'error outline-n-ruby-8 dark:outline-n-ruby-8 hover:outline-n-ruby-9 dark:hover:outline-n-ruby-9 disabled:outline-n-ruby-8 dark:disabled:outline-n-ruby-8':
          hasError,
        'outline-n-strong hover:outline-n-slate-7 focus:outline-n-brand':
          !hasError,
        'h-11 px-3 py-2': spacing === 'base',
        'px-3 py-2 mb-0 sm:leading-6': spacing === 'compact',
        'pl-9': icon,
        'pr-11': isPasswordField,
      }"
    />
    <button
      v-if="isPasswordField"
      type="button"
      class="absolute inset-y-0 grid w-11 p-0 rounded-lg end-0 place-items-center text-n-slate-11 hover:text-n-slate-12 focus-visible:outline focus-visible:outline-2 focus-visible:-outline-offset-2 focus-visible:outline-n-brand"
      :aria-label="
        isPasswordVisible
          ? t('COMMON.HIDE_PASSWORD')
          : t('COMMON.SHOW_PASSWORD')
      "
      :aria-pressed="isPasswordVisible"
      @click="isPasswordVisible = !isPasswordVisible"
    >
      <Icon
        class="size-4"
        :icon="isPasswordVisible ? 'i-lucide-eye-off' : 'i-lucide-eye'"
      />
    </button>
  </WithLabel>
</template>

<style scoped>
/* Browsers paint an autofilled field their own colour, unreadable in dark mode. */
.auth-input:-webkit-autofill,
.auth-input:-webkit-autofill:hover,
.auth-input:-webkit-autofill:focus {
  -webkit-text-fill-color: rgb(var(--slate-12));
  caret-color: rgb(var(--slate-12));
  box-shadow: 0 0 0 100px rgb(var(--slate-3)) inset;
}
</style>
