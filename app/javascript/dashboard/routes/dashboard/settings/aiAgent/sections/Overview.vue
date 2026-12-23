<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import { parseAPIErrorResponse } from 'dashboard/store/utils/api';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Button from 'dashboard/components-next/button/Button.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import AgentState from '../components/AgentState.vue';
import OperationStatus from '../components/OperationStatus.vue';
import { readinessDot, readinessKey } from '../agentReadiness';

const props = defineProps({
  agent: { type: Object, required: true },
  inboxes: { type: Array, required: true },
});
const emit = defineEmits(['goTo', 'review']);
const { t } = useI18n();
const store = useAiAgentsStore();
const retentionDays = ref(store.settings.memoryRetentionDays ?? 365);
const savingRetention = ref(false);
const saveRetention = async () => {
  savingRetention.value = true;
  try {
    await AiAgentsAPI.saveMemoryRetention(retentionDays.value);
    await store.fetchSettings();
    useAlert(t('AI_AGENT.MEMORY.RETENTION_SAVED'));
  } catch (e) {
    useAlert(String(parseAPIErrorResponse(e)));
  } finally {
    savingRetention.value = false;
  }
};

const channelStates = computed(
  () =>
    new Map(
      (props.agent.readiness?.channels || []).map(({ id, state }) => [
        id,
        state,
      ])
    )
);
const channels = computed(() =>
  (props.agent.channels || []).map(channel => ({
    ...channel,
    name:
      props.inboxes.find(inbox => inbox.id === channel.inboxId)?.name ||
      channel.inboxName,
    state: channelStates.value.get(channel.id) || 'channel_off',
  }))
);

const togglePause = async () => {
  const paused = !store.settings.paused;
  try {
    await store.setPaused(paused);
    useAlert(t(`AI_AGENT.CENTRAL.OVERVIEW.${paused ? 'PAUSED' : 'RESUMED'}`));
  } catch (error) {
    useAlert(error.message);
  }
};

// Remounts the switch after a refusal ("publish first"), so it shows the saved value.
const agentAttempts = ref(0);
const toggleAgent = async () => {
  try {
    const saved = await store.save({
      id: props.agent.id,
      enabled: !props.agent.enabled,
    });
    useAlert(t(saved.enabled ? 'AI_AGENT.ACTIVATED' : 'AI_AGENT.DEACTIVATED'));
  } catch (error) {
    useAlert(error.message);
    agentAttempts.value += 1;
  }
};
</script>

<template>
  <div class="flex flex-col gap-5">
    <AgentState
      :agent="agent"
      @go-to="section => emit('goTo', section)"
      @review="emit('review')"
    />

    <button
      v-if="!agent.businessDescription?.trim()"
      type="button"
      class="flex items-center w-full gap-2 px-4 py-3 text-sm border-0 rounded-lg text-start bg-n-amber-2 text-n-amber-11 hover:bg-n-amber-3"
      @click="emit('goTo', 'behavior')"
    >
      <span class="i-lucide-alert-triangle size-4 shrink-0" />
      <span class="flex-1 min-w-0">
        {{ t('AI_AGENT.CENTRAL.OVERVIEW.ATTENTION.NO_COMPANY') }}
      </span>
      <span class="i-lucide-chevron-right size-4 shrink-0 rtl:rotate-180" />
    </button>

    <section v-if="channels.length">
      <h2 class="mb-1 text-sm font-semibold text-n-slate-12">
        {{ t('AI_AGENT.CENTRAL.OVERVIEW.CHANNELS') }}
      </h2>
      <ul class="p-0 m-0 list-none divide-y divide-n-weak">
        <li
          v-for="channel in channels"
          :key="channel.id"
          class="flex flex-wrap items-baseline justify-between py-3 gap-x-4 gap-y-1"
        >
          <span class="text-sm break-words text-n-slate-12">
            {{ channel.name }}
          </span>
          <span class="flex items-baseline gap-2 text-sm text-n-slate-11">
            <span
              class="self-center rounded-full size-1.5 shrink-0"
              :class="readinessDot(channel.state)"
              aria-hidden="true"
            />
            {{ t(readinessKey(channel.state, 'CHANNEL')) }}
          </span>
        </li>
      </ul>
    </section>

    <section>
      <h2 class="mb-1 text-sm font-semibold text-n-slate-12">
        {{ t('AI_AGENT.CENTRAL.OVERVIEW.CONTROLS') }}
      </h2>
      <div class="divide-y divide-n-weak">
        <div class="flex items-center justify-between gap-4 py-3">
          <div class="min-w-0">
            <span class="block text-sm text-n-slate-12">
              {{
                t('AI_AGENT.CENTRAL.OVERVIEW.AGENT_SWITCH', {
                  name: agent.name,
                })
              }}
            </span>
            <span class="block text-xs leading-5 text-n-slate-11">
              {{ t('AI_AGENT.CENTRAL.OVERVIEW.AGENT_SWITCH_HELP') }}
            </span>
          </div>
          <Switch
            :key="`agent-${agent.enabled}-${agentAttempts}`"
            :model-value="agent.enabled"
            :aria-label="
              t('AI_AGENT.CENTRAL.OVERVIEW.AGENT_SWITCH', { name: agent.name })
            "
            @change="toggleAgent"
          />
        </div>
        <div class="flex items-center justify-between gap-4 py-3">
          <div class="min-w-0">
            <span class="block text-sm text-n-slate-12">
              {{ t('AI_AGENT.CENTRAL.OVERVIEW.PAUSE_SWITCH') }}
            </span>
            <span class="block text-xs leading-5 text-n-slate-11">
              {{ t('AI_AGENT.CENTRAL.OVERVIEW.PAUSE_OFF_HELP') }}
            </span>
          </div>
          <Switch
            :model-value="store.settings.paused"
            :aria-label="t('AI_AGENT.CENTRAL.OVERVIEW.PAUSE_SWITCH')"
            @change="togglePause"
          />
        </div>
      </div>
    </section>

    <OperationStatus :agent="agent" :provider="store.provider" />

    <details class="pb-3 -mt-5 border-b border-n-weak pt-3">
      <summary class="cursor-pointer text-sm font-medium text-n-slate-12">
        {{ t('AI_AGENT.MEMORY.RETENTION') }}
      </summary>
      <form
        class="mt-3 flex flex-wrap items-end gap-2"
        @submit.prevent="saveRetention"
      >
        <label class="grid gap-1 text-sm text-n-slate-11">
          {{ t('AI_AGENT.MEMORY.RETENTION_DAYS') }}
          <input
            v-model.number="retentionDays"
            type="number"
            min="30"
            max="730"
            required
            class="!mb-0"
          />
        </label>
        <Button
          type="submit"
          sm
          outline
          :is-loading="savingRetention"
          :label="t('AI_AGENT.MEMORY.CONFIRM')"
        />
      </form>
    </details>
  </div>
</template>
