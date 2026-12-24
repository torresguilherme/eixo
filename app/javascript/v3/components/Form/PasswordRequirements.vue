<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Icon from 'dashboard/components-next/icon/Icon.vue';

const props = defineProps({
  password: { type: String, default: '' },
  // After a refused submit, what is still missing stands out.
  showMissing: { type: Boolean, default: false },
});
const MIN_PASSWORD_LENGTH = 6;
const SPECIAL_CHAR_REGEX = /[!@#$%^&*()_+\-=[\]{}|'"/\\.,`<>:;?~]/;

const { t } = useI18n();

const requirements = computed(() => {
  const password = props.password || '';
  return [
    {
      id: 'length',
      met: password.length >= MIN_PASSWORD_LENGTH,
      label: t('REGISTER.PASSWORD.REQUIREMENTS_LENGTH', {
        min: MIN_PASSWORD_LENGTH,
      }),
    },
    {
      id: 'uppercase',
      met: /[A-Z]/.test(password),
      label: t('REGISTER.PASSWORD.REQUIREMENTS_UPPERCASE'),
    },
    {
      id: 'lowercase',
      met: /[a-z]/.test(password),
      label: t('REGISTER.PASSWORD.REQUIREMENTS_LOWERCASE'),
    },
    {
      id: 'number',
      met: /[0-9]/.test(password),
      label: t('REGISTER.PASSWORD.REQUIREMENTS_NUMBER'),
    },
    {
      id: 'special',
      met: SPECIAL_CHAR_REGEX.test(password),
      label: t('REGISTER.PASSWORD.REQUIREMENTS_SPECIAL'),
    },
  ];
});
</script>

<template>
  <ul
    role="list"
    class="grid grid-cols-1 gap-x-4 gap-y-1 p-0 m-0 text-xs list-none sm:grid-cols-2"
  >
    <li
      v-for="item in requirements"
      :key="item.id"
      class="flex items-start gap-1.5 leading-5"
      :class="{
        'text-n-slate-12': item.met,
        'text-n-slate-11': !item.met && !showMissing,
        'text-n-ruby-11': !item.met && showMissing,
      }"
    >
      <Icon
        class="flex-none size-3 mt-1"
        :icon="item.met ? 'i-lucide-check' : 'i-lucide-minus'"
        aria-hidden="true"
      />
      <span>{{ item.label }}</span>
    </li>
  </ul>
</template>
