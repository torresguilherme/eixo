<script setup>
import { useStorage } from '@vueuse/core';
import Button from 'dashboard/components-next/button/Button.vue';

const props = defineProps({
  accountId: { type: Number, required: true },
});
const dismissed = useStorage(
  `eixo:hosted-demo:orientation:${props.accountId}`,
  false
);
</script>

<template>
  <section
    v-show="!dismissed"
    class="shrink-0 border-b border-n-weak bg-n-solid-1 px-4 py-4 sm:px-5"
    aria-labelledby="hosted-demo-orientation-heading"
  >
    <div class="flex flex-wrap items-start justify-between gap-x-6 gap-y-2">
      <div class="min-w-0 flex-1">
        <h2 id="hosted-demo-orientation-heading" class="text-heading-3">
          {{ $t('HOSTED_DEMO.ORIENTATION.TITLE') }}
        </h2>
        <p class="mb-0 mt-1 text-sm text-n-slate-11">
          {{ $t('HOSTED_DEMO.ORIENTATION.DESCRIPTION') }}
        </p>
      </div>
      <Button
        ghost
        sm
        slate
        icon="i-lucide-x"
        :aria-label="$t('HOSTED_DEMO.ORIENTATION.DISMISS')"
        @click="dismissed = true"
      />
    </div>
    <router-link
      :to="{ name: 'contacts_dashboard_index' }"
      class="mt-2 inline-block py-1 text-sm font-semibold text-link"
    >
      {{ $t('HOSTED_DEMO.ORIENTATION.ACTION') }}
    </router-link>
  </section>
</template>
