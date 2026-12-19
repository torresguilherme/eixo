<script setup>
import { ref, computed, onMounted, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Button from 'dashboard/components-next/button/Button.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import DropdownMenu from 'dashboard/components-next/dropdown-menu/DropdownMenu.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import ProviderStep from '../components/ProviderStep.vue';
import UsagePanel from '../components/UsagePanel.vue';

const props = defineProps({
  agent: { type: Object, required: true },
  inboxes: { type: Array, required: true },
});
const { t } = useI18n();
const store = useAiAgentsStore();

const openMenuId = ref(null);

const channels = computed(() =>
  (props.agent.channels || []).map(channel => ({
    ...channel,
    inbox: props.inboxes.find(inbox => inbox.id === channel.inboxId),
  }))
);

// Inboxes that do not yet have an agent attached to this agent.
const availableInboxes = computed(() =>
  props.inboxes.filter(
    inbox => !channels.value.some(channel => channel.inboxId === inbox.id)
  )
);

const modeOptions = [
  { value: 'auto', label: t('AI_AGENT.CENTRAL.CHANNELS.MODES.auto') },
  { value: 'suggest', label: t('AI_AGENT.CENTRAL.CHANNELS.MODES.suggest') },
  { value: 'off', label: t('AI_AGENT.CENTRAL.CHANNELS.MODES.off') },
];

const scheduleOptions = [
  { value: 'always', label: t('AI_AGENT.BEHAVIOR.SCHEDULES.always.LABEL') },
  {
    value: 'outside_business_hours',
    label: t('AI_AGENT.BEHAVIOR.SCHEDULES.outside_business_hours.LABEL'),
  },
];

const setMode = async (channel, mode) => {
  const result = await store.updateChannel(props.agent.id, channel.id, {
    mode,
  });
  if (result instanceof Error) useAlert(result.message);
};

const setSchedule = async (channel, schedule) => {
  const result = await store.updateChannel(props.agent.id, channel.id, {
    schedule,
  });
  if (result instanceof Error) useAlert(result.message);
};

const attach = async inboxId => {
  const result = await store.createChannel(props.agent.id, {
    inbox_id: inboxId,
    mode: 'auto',
    schedule: 'always',
  });
  if (result instanceof Error) useAlert(result.message);
};

const detach = async channel => {
  openMenuId.value = null;
  const result = await store.destroyChannel(props.agent.id, channel.id);
  if (result instanceof Error) useAlert(result.message);
};

const channelIcon = channel =>
  channel.channelType === 'Channel::Whatsapp'
    ? 'i-ri-whatsapp-line'
    : 'i-lucide-message-circle';

onMounted(() => store.fetchSettings());
watch(
  () => props.agent.id,
  () => store.fetchSettings()
);
</script>

<template>
  <div class="flex flex-col gap-6">
    <!-- Provider (reused, never exposes the key) -->
    <ProviderStep
      :provider="store.provider"
      :save-provider="store.saveProvider"
      :list-models="store.listModels"
    />

    <!-- Channels -->
    <section class="flex flex-col gap-3">
      <div class="flex flex-col gap-0.5">
        <h2 class="m-0 text-sm font-semibold text-n-slate-12">
          {{ t('AI_AGENT.CENTRAL.CHANNELS.TITLE') }}
        </h2>
        <span class="text-xs text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.CHANNELS.HELP') }}
        </span>
      </div>

      <p
        class="flex items-start gap-2 p-3 m-0 text-xs rounded-lg bg-n-blue-2 text-n-blue-11"
      >
        <span class="i-lucide-info size-4 flex-shrink-0" />
        {{ t('AI_AGENT.CENTRAL.CHANNELS.SUGGEST_NOTICE') }}
      </p>

      <div
        v-for="channel in channels"
        :key="channel.id"
        class="flex flex-col gap-3 p-3 rounded-lg outline outline-1 -outline-offset-1 outline-n-weak bg-n-solid-1"
      >
        <div class="flex items-center justify-between gap-3">
          <div class="flex items-center gap-2 min-w-0">
            <Icon :icon="channelIcon(channel)" class="size-4 text-n-slate-11" />
            <span class="text-sm font-medium truncate text-n-slate-12">
              {{ channel.inbox?.name || channel.inboxName }}
            </span>
          </div>
          <div class="relative flex items-center group">
            <Button
              ghost
              slate
              xs
              icon="i-lucide-more-vertical"
              :aria-label="t('AI_AGENT.CENTRAL.CHANNELS.ACTIONS')"
              @click="
                openMenuId = openMenuId === channel.id ? null : channel.id
              "
            />
            <DropdownMenu
              v-if="openMenuId === channel.id"
              v-on-clickaway="() => (openMenuId = null)"
              class="mt-1 ltr:right-0 rtl:left-0 top-full"
              :menu-items="[
                {
                  label: t('AI_AGENT.CENTRAL.CHANNELS.DETACH'),
                  action: 'detach',
                  icon: 'i-lucide-unlink',
                },
              ]"
              @action="detach(channel)"
            />
          </div>
        </div>

        <div class="grid gap-3 sm:grid-cols-2">
          <label class="flex flex-col gap-1.5">
            <span class="text-xs font-medium text-n-slate-11">
              {{ t('AI_AGENT.CENTRAL.CHANNELS.MODE') }}
            </span>
            <Select
              :model-value="channel.mode"
              size="sm"
              :options="modeOptions"
              @update:model-value="value => setMode(channel, value)"
            />
          </label>
          <label class="flex flex-col gap-1.5">
            <span class="text-xs font-medium text-n-slate-11">
              {{ t('AI_AGENT.CENTRAL.CHANNELS.SCHEDULE') }}
            </span>
            <Select
              :model-value="channel.schedule"
              size="sm"
              :options="scheduleOptions"
              @update:model-value="value => setSchedule(channel, value)"
            />
          </label>
        </div>

        <span v-if="channel.mode === 'suggest'" class="text-xs text-n-blue-11">
          {{ t('AI_AGENT.CENTRAL.CHANNELS.SUGGEST_ROW') }}
        </span>
      </div>

      <div v-if="!channels.length" class="text-sm text-n-slate-11">
        {{ t('AI_AGENT.CENTRAL.CHANNELS.EMPTY') }}
      </div>

      <!-- Attach an inbox -->
      <div
        v-if="availableInboxes.length"
        class="flex flex-wrap items-center gap-2"
      >
        <Select
          model-value=""
          size="sm"
          class="w-64"
          :aria-label="t('AI_AGENT.CENTRAL.CHANNELS.ATTACH')"
          :placeholder="t('AI_AGENT.CENTRAL.CHANNELS.ATTACH')"
          :options="
            availableInboxes.map(inbox => ({
              value: inbox.id,
              label: inbox.name,
            }))
          "
          @update:model-value="attach"
        />
      </div>
    </section>

    <!-- Immediate pause control -->
    <section
      class="flex flex-wrap items-center justify-between gap-3 px-4 py-3 rounded-lg outline outline-1 -outline-offset-1"
      :class="
        store.settings.paused
          ? 'outline-n-ruby-6 bg-n-ruby-2'
          : 'outline-n-weak bg-n-solid-1'
      "
    >
      <span class="flex flex-col gap-0.5">
        <span class="text-sm font-medium text-n-slate-12">
          {{
            store.settings.paused
              ? t('AI_AGENT.CENTRAL.OVERVIEW.PAUSE_ON')
              : t('AI_AGENT.CENTRAL.OVERVIEW.PAUSE_OFF')
          }}
        </span>
        <span class="text-xs text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.CHANNELS.PAUSE_HELP') }}
        </span>
      </span>
      <Button
        v-if="!store.settings.paused"
        ruby
        size="sm"
        icon="i-lucide-pause"
        :label="t('AI_AGENT.CENTRAL.CHANNELS.PAUSE')"
        @click="store.setPaused(true)"
      />
      <Button
        v-else
        teal
        size="sm"
        icon="i-lucide-play"
        :label="t('AI_AGENT.CENTRAL.CHANNELS.RESUME')"
        @click="store.setPaused(false)"
      />
    </section>
    <UsagePanel :agent-id="agent.id" :inboxes="inboxes" />
  </div>
</template>
