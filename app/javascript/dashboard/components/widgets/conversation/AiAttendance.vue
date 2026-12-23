<script setup>
import { computed, onMounted, onUnmounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { vOnClickOutside } from '@vueuse/components';
import { emitter } from 'shared/helpers/mitt';
import { BUS_EVENTS } from 'shared/constants/busEvents';
import { useAlert } from 'dashboard/composables';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import ConversationAPI from 'dashboard/api/conversations';
import Button from 'dashboard/components-next/button/Button.vue';
import DropdownMenu from 'dashboard/components-next/dropdown-menu/DropdownMenu.vue';

// Who answers this conversation, the AI agent or the team, and how to change it.
const props = defineProps({
  conversationId: { type: Number, required: true },
  activity: { type: String, default: '' },
});

const { t } = useI18n();
const { run } = useAbortableRequest();
const attendance = ref(null);
const isOpen = ref(false);
const busy = ref(false);

const ICONS = {
  agent: 'i-lucide-bot',
  team: 'i-lucide-user-round',
  off: 'i-lucide-bot-off',
};

const state = computed(() => attendance.value?.state);
const name = computed(() => attendance.value?.agent_name);

const label = computed(() => {
  if (state.value === 'team') return t('AI_AGENT.ATTENDANCE.TEAM');
  if (state.value === 'off') return t('AI_AGENT.ATTENDANCE.OFF');
  return attendance.value.answering
    ? t('AI_AGENT.ATTENDANCE.AGENT', { name: name.value })
    : t('AI_AGENT.ATTENDANCE.AGENT_IDLE', { name: name.value });
});

const help = computed(() => {
  if (state.value === 'off') return t('AI_AGENT.ATTENDANCE.OFF_HELP');
  if (state.value === 'agent') {
    return attendance.value.answering
      ? t('AI_AGENT.ATTENDANCE.AGENT_HELP')
      : t('AI_AGENT.ATTENDANCE.AGENT_IDLE_HELP');
  }
  return attendance.value.resume_after_close
    ? t('AI_AGENT.ATTENDANCE.TEAM_RESUMES_HELP')
    : t('AI_AGENT.ATTENDANCE.TEAM_HELP');
});

const actions = computed(() =>
  [
    {
      value: 'team',
      label: t('AI_AGENT.ATTENDANCE.TAKE_OVER'),
      icon: ICONS.team,
      shown: state.value === 'agent',
    },
    {
      value: 'agent',
      label: t('AI_AGENT.ATTENDANCE.GIVE_BACK', { name: name.value }),
      icon: ICONS.agent,
      shown: state.value !== 'agent',
    },
    {
      value: 'off',
      label: t('AI_AGENT.ATTENDANCE.TURN_OFF'),
      icon: ICONS.off,
      shown: state.value !== 'off',
    },
  ]
    .filter(item => item.shown)
    .map(({ shown, ...item }) => ({ ...item, action: item.value }))
);

const refresh = async () => {
  const id = props.conversationId;
  try {
    const response = await run(signal =>
      ConversationAPI.getAiAttendance(id, { signal })
    );
    if (!response || id !== props.conversationId) return;
    attendance.value = response.data.available ? response.data : null;
  } catch {
    // The control is an extra: without it the conversation works as before.
  }
};

const change = async ({ value }) => {
  isOpen.value = false;
  if (busy.value) return;
  const id = props.conversationId;
  busy.value = true;
  try {
    const { data } = await ConversationAPI.setAiAttendance(id, value);
    if (id === props.conversationId) attendance.value = data;
  } catch {
    useAlert(t('AI_AGENT.ATTENDANCE.ERROR'));
    refresh();
  } finally {
    busy.value = false;
  }
};

watch(() => props.activity, refresh);
watch(
  () => props.conversationId,
  () => {
    attendance.value = null;
    isOpen.value = false;
    refresh();
  }
);
onMounted(() => {
  emitter.on(BUS_EVENTS.WEBSOCKET_RECONNECT, refresh);
  refresh();
});
onUnmounted(() => emitter.off(BUS_EVENTS.WEBSOCKET_RECONNECT, refresh));
</script>

<template>
  <div
    v-if="attendance"
    v-on-click-outside="() => (isOpen = false)"
    class="relative"
    @keydown.esc="isOpen = false"
  >
    <Button
      sm
      faded
      :color="state === 'agent' && attendance.answering ? 'teal' : 'slate'"
      :icon="ICONS[state]"
      :label="label"
      :is-loading="busy"
      aria-haspopup="true"
      :aria-expanded="isOpen"
      @click="isOpen = !isOpen"
    />
    <div
      v-if="isOpen"
      class="absolute top-full z-50 mt-1 w-80 max-w-[calc(100vw-2rem)] start-0 xl:start-auto xl:end-0"
    >
      <DropdownMenu :menu-items="actions" class="w-full" @action="change">
        <template #footer>
          <p class="m-0 px-2 py-1.5 text-xs text-n-slate-11">{{ help }}</p>
        </template>
      </DropdownMenu>
    </div>
  </div>
</template>
