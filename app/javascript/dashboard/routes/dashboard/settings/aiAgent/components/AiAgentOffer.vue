<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import Button from 'dashboard/components-next/button/Button.vue';

// Shown right after a WhatsApp number is connected (any method), so the
// company can put the AI agent to answer on it.
const props = defineProps({
  inboxId: { type: [Number, String], required: true },
});

const { t } = useI18n();
const router = useRouter();
const { accountScopedRoute } = useAccount();
const dismissed = ref(false);

const openSetup = () =>
  router.push(
    accountScopedRoute(
      'settings_ai_agent_central',
      {},
      { inboxId: props.inboxId }
    )
  );
</script>

<template>
  <div
    v-if="!dismissed"
    class="flex flex-col gap-3 p-5 mt-6 text-left rounded-lg outline outline-1 outline-n-teal-6 bg-n-teal-2 sm:flex-row sm:items-center"
  >
    <span
      class="flex items-center justify-center flex-shrink-0 rounded-full size-10 bg-n-teal-9 text-white"
    >
      <span class="i-lucide-headset size-5" />
    </span>
    <div class="flex flex-col flex-1 gap-1">
      <p class="text-sm font-semibold text-n-slate-12">
        {{ t('AI_AGENT.OFFER.TITLE') }}
      </p>
      <p class="text-sm text-n-slate-11">
        {{ t('AI_AGENT.OFFER.DESCRIPTION') }}
      </p>
    </div>
    <div class="flex gap-2">
      <Button
        sm
        ghost
        slate
        :label="t('AI_AGENT.OFFER.LATER')"
        @click="dismissed = true"
      />
      <Button
        sm
        teal
        icon="i-lucide-headset"
        :label="t('AI_AGENT.OFFER.ACTION')"
        @click="openSetup"
      />
    </div>
  </div>
</template>
