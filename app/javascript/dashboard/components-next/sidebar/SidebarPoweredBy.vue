<script setup>
import { useI18n } from 'vue-i18n';

defineProps({
  isCollapsed: { type: Boolean, default: false },
});

const { t } = useI18n();

// Atribuição obrigatória: o produto usa o Chatwoot como base.
const CHATWOOT_URL = 'https://www.chatwoot.com';
</script>

<template>
  <div v-show="!isCollapsed" class="w-full px-2 pb-1 text-center">
    <a
      :href="CHATWOOT_URL"
      target="_blank"
      rel="noopener noreferrer"
      class="text-xs no-underline transition-colors text-n-slate-10 hover:text-n-slate-12 hover:underline"
    >
      {{ t('SIDEBAR.BASED_ON_CHATWOOT') }}
    </a>
  </div>
</template>
