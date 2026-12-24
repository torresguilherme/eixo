<script setup>
import { useI18n } from 'vue-i18n';
import SafetyGuide from '../settings/inbox/whatsapp/SafetyGuide.vue';

const { t } = useI18n();
</script>

<template>
  <main class="w-full h-full overflow-y-auto bg-n-surface-1">
    <article class="max-w-2xl px-6 py-10 mx-auto">
      <h1
        class="mb-4 text-xl font-medium tracking-tight text-balance text-n-slate-12"
      >
        {{ t('WHATSAPP_GUIDE.TITLE') }}
      </h1>
      <SafetyGuide />
    </article>
  </main>
</template>
