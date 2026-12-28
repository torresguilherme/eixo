<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import {
  HOSTED_DEMO_DATA_ROUTE,
  HOSTED_DEMO_STATUS,
  demoDaysRemaining,
} from './useHostedDemo';

const props = defineProps({
  demo: { type: Object, required: true },
});
const { t } = useI18n();
const message = computed(() => {
  if (props.demo.status === HOSTED_DEMO_STATUS.ACTIVE) {
    return t('HOSTED_DEMO.STATUS.DAYS_LEFT', {
      count: demoDaysRemaining(props.demo),
    });
  }
  if (props.demo.status === HOSTED_DEMO_STATUS.EXPORT_ONLY) {
    return t('HOSTED_DEMO.STATUS.EXPORT_ONLY');
  }
  if (props.demo.status === HOSTED_DEMO_STATUS.EXPIRED) {
    return t('HOSTED_DEMO.STATUS.EXPIRED');
  }
  return t('HOSTED_DEMO.STATUS.AWAITING');
});
</script>

<template>
  <aside
    class="flex shrink-0 flex-wrap items-center justify-between gap-x-6 gap-y-1 border-b border-n-weak bg-n-alpha-1 py-2 ps-14 pe-4 text-sm text-n-slate-12 md:px-5"
  >
    <span role="status">
      {{ message }}
    </span>
    <router-link
      :to="{ name: HOSTED_DEMO_DATA_ROUTE }"
      class="py-1 font-semibold text-link"
    >
      {{ $t('HOSTED_DEMO.DATA.TITLE') }}
    </router-link>
  </aside>
</template>
