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
  name: 'settings_ai_agent_central',
  params: { accountId: props.accountId },
}));

onMounted(() => {
  if (!store.hasLoaded) store.fetch().catch(() => {});
});
</script>

<template>
  <router-link
    :to="setupRoute"
    class="flex items-center gap-3 px-4 py-3 transition-colors border rounded-lg border-n-weak bg-n-solid-1 hover:bg-n-alpha-1 focus-visible:outline focus-visible:outline-2 focus-visible:outline-n-brand"
  >
    <span class="i-lucide-headset size-4 shrink-0 text-n-slate-11" />
    <span class="flex flex-col flex-1 min-w-0">
      <span class="flex items-center gap-2 text-sm font-medium text-n-slate-12">
        {{ t('AI_AGENT.HOME.TITLE') }}
        <span
          class="rounded-full size-1.5"
          :class="isActive ? 'bg-n-teal-9' : 'bg-n-slate-8'"
          aria-hidden="true"
        />
      </span>
      <span class="text-xs truncate text-n-slate-11">
        {{
          isActive
            ? t('AI_AGENT.HOME.ACTIVE', { inboxes: inboxNames })
            : t('AI_AGENT.HOME.INACTIVE')
        }}
      </span>
    </span>
    <span
      class="inline-flex items-center gap-1 text-xs font-medium shrink-0 text-n-slate-11"
    >
      {{ isActive ? t('AI_AGENT.HOME.MANAGE') : t('AI_AGENT.HOME.SETUP') }}
      <span class="i-lucide-chevron-right size-4" />
    </span>
  </router-link>
</template>
