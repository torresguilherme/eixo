<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Icon from 'dashboard/components-next/icon/Icon.vue';

const props = defineProps({
  agents: { type: Array, required: true },
  inboxes: { type: Array, required: true },
  selectedId: { type: Number, default: null },
});
const emit = defineEmits(['select']);
const { t } = useI18n();

// Only agents whose inbox still exists here (one agent per inbox).
const live = computed(() =>
  props.agents
    .map(agent => ({
      ...agent,
      inbox: props.inboxes.find(inbox => inbox.id === agent.inboxId),
    }))
    .filter(agent => agent.inbox)
);

const channelIcon = agent =>
  agent.inbox?.channel_type === 'Channel::Whatsapp'
    ? 'i-ri-whatsapp-line'
    : 'i-lucide-message-circle';

const statusOf = agent => {
  if (!agent.enabled)
    return { key: 'paused', label: t('AI_AGENT.CENTRAL.STATUS.PAUSED') };
  return { key: 'active', label: t('AI_AGENT.CENTRAL.STATUS.ACTIVE') };
};
</script>

<template>
  <div
    class="flex gap-1 p-1 overflow-x-auto no-scrollbar rounded-lg bg-n-alpha-1"
    role="tablist"
  >
    <button
      v-for="agent in live"
      :key="agent.id"
      type="button"
      role="tab"
      :aria-selected="agent.id === selectedId"
      class="flex items-center gap-2 px-3 py-1.5 text-sm rounded-md transition-colors shrink-0"
      :class="
        agent.id === selectedId
          ? 'bg-n-solid-1 text-n-slate-12 font-medium outline outline-1 -outline-offset-1 outline-n-weak'
          : 'text-n-slate-11 hover:text-n-slate-12'
      "
      @click="emit('select', agent.id)"
    >
      <Icon :icon="channelIcon(agent)" class="size-4 text-n-slate-11" />
      <span class="max-w-[12rem] truncate">{{ agent.name }}</span>
      <span
        class="size-1.5 rounded-full"
        :class="
          statusOf(agent).key === 'active' ? 'bg-n-teal-9' : 'bg-n-slate-7'
        "
        :aria-label="statusOf(agent).label"
      />
    </button>
  </div>
</template>
