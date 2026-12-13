<script setup>
import { computed, onMounted } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';

// The AI agent at a glance for administrators: where it is answering, or an
// invitation to set it up.
const props = defineProps({
  accountId: { type: [Number, String], required: true },
});

const { t } = useI18n();
const store = useAiAgentsStore();

const activeAgents = computed(() => store.getActiveAgents);
const isActive = computed(() => activeAgents.value.length > 0);
const inboxNames = computed(() =>
  activeAgents.value.map(agent => agent.inboxName).join(', ')
);
const setupRoute = computed(() => ({
  name: 'settings_ai_agent',
  params: { accountId: props.accountId },
}));

onMounted(() => {
  if (!store.hasLoaded) store.fetch().catch(() => {});
});
</script>

<template>
  <router-link
    :to="setupRoute"
    class="flex items-center gap-4 p-4 rounded-2xl outline outline-1 transition-colors"
    :class="
      isActive
        ? 'outline-n-teal-6 bg-n-teal-2 hover:bg-n-teal-3'
        : 'outline-n-weak bg-n-solid-1 hover:bg-n-alpha-1'
    "
  >
    <span
      class="relative flex items-center justify-center flex-shrink-0 rounded-xl size-10 bg-n-teal-9 text-white"
    >
      <span class="i-lucide-sparkles size-5" />
      <span
        v-if="isActive"
        class="absolute -top-0.5 -right-0.5 rounded-full size-3 bg-n-teal-11 outline outline-2 outline-n-teal-2"
      />
    </span>
    <span class="flex flex-col flex-1 min-w-0">
      <span class="text-sm font-semibold text-n-slate-12">
        {{ t('AI_AGENT.HOME.TITLE') }}
      </span>
      <span class="text-sm truncate text-n-slate-11">
        {{
          isActive
            ? t('AI_AGENT.HOME.ACTIVE', { inboxes: inboxNames })
            : t('AI_AGENT.HOME.INACTIVE')
        }}
      </span>
    </span>
    <span
      class="inline-flex items-center gap-1 text-sm font-medium text-n-teal-11"
    >
      {{ isActive ? t('AI_AGENT.HOME.MANAGE') : t('AI_AGENT.HOME.SETUP') }}
      <span class="i-lucide-arrow-right size-4" />
    </span>
  </router-link>
</template>
