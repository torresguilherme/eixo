<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import { readinessDot, readinessKey, readinessState } from '../agentReadiness';

const props = defineProps({
  agents: { type: Array, required: true },
  inboxes: { type: Array, required: true },
  selectedId: { type: Number, default: null },
});
const emit = defineEmits(['select']);
const { t } = useI18n();

// An agent without a channel stays listed: this is where one is added to it.
const live = computed(() =>
  props.agents.map(agent => ({
    ...agent,
    inbox: props.inboxes.find(inbox => inbox.id === agent.inboxId),
  }))
);

const channelIcon = agent =>
  agent.inbox?.channel_type === 'Channel::Whatsapp'
    ? 'i-ri-whatsapp-line'
    : 'i-lucide-message-circle';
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
        :class="readinessDot(readinessState(agent))"
        role="img"
        :aria-label="t(readinessKey(readinessState(agent), 'TITLE'))"
        :title="t(readinessKey(readinessState(agent), 'TITLE'))"
      />
    </button>
  </div>
</template>
