<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import { parseAPIErrorResponse } from 'dashboard/store/utils/api';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Button from 'dashboard/components-next/button/Button.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import OperationStatus from '../components/OperationStatus.vue';

const props = defineProps({
  agent: { type: Object, required: true },
  inboxes: { type: Array, required: true },
});
const emit = defineEmits(['go-to']);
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

const channels = computed(() =>
  (props.agent.channels || []).map(channel => ({
    ...channel,
    inbox: props.inboxes.find(inbox => inbox.id === channel.inboxId),
  }))
);

// Problems that need attention, computed from what actually exists.
const attention = computed(() => {
  const items = [];
  if (!store.apiKeyConfigured) {
    items.push({
      key: 'no_provider',
      to: 'channels',
      label: t('AI_AGENT.CENTRAL.OVERVIEW.ATTENTION.NO_PROVIDER'),
    });
  }
  if (!channels.value.length) {
    items.push({
      key: 'no_channel',
      to: 'channels',
      label: t('AI_AGENT.CENTRAL.OVERVIEW.ATTENTION.NO_CHANNEL'),
    });
  }
  if (!props.agent.businessDescription?.trim()) {
    items.push({
      key: 'no_company',
      to: 'behavior',
      label: t('AI_AGENT.CENTRAL.OVERVIEW.ATTENTION.NO_COMPANY'),
    });
  }
  if (!props.agent.enabled) {
    items.push({
      key: 'paused',
      to: 'channels',
      label: t('AI_AGENT.CENTRAL.OVERVIEW.ATTENTION.PAUSED'),
    });
  }
  return items;
});

const togglePause = async () => {
  const paused = !store.settings.paused;
  const result = await store.setPaused(paused);
  if (result && !(result instanceof Error)) {
    useAlert(
      t(
        paused
          ? 'AI_AGENT.CENTRAL.OVERVIEW.PAUSED'
          : 'AI_AGENT.CENTRAL.OVERVIEW.RESUMED'
      )
    );
  }
};

const toggleAgent = async () => {
  try {
    const saved = await store.save({
      id: props.agent.id,
      enabled: !props.agent.enabled,
    });
    useAlert(t(saved.enabled ? 'AI_AGENT.ACTIVATED' : 'AI_AGENT.DEACTIVATED'));
  } catch (error) {
    useAlert(error.message);
  }
};
</script>

<template>
  <div class="flex flex-col gap-5">
    <OperationStatus :agent="agent" :paused="store.settings.paused" />
    <!-- Emergency pause -->
    <section
      class="flex flex-wrap items-center justify-between gap-3 px-4 py-3 rounded-lg outline outline-1 -outline-offset-1"
      :class="
        store.settings.paused
          ? 'outline-n-ruby-6 bg-n-ruby-2'
          : 'outline-n-weak bg-n-solid-1'
      "
    >
      <span class="flex flex-col gap-0.5 min-w-0">
        <span
          class="flex items-center gap-2 text-sm font-medium text-n-slate-12"
        >
          <span
            class="size-1.5 rounded-full"
            :class="store.settings.paused ? 'bg-n-ruby-9' : 'bg-n-slate-9'"
          />
          {{
            store.settings.paused
              ? t('AI_AGENT.CENTRAL.OVERVIEW.PAUSE_ON')
              : t('AI_AGENT.CENTRAL.OVERVIEW.PAUSE_OFF')
          }}
        </span>
        <span class="text-xs text-n-slate-11">
          {{
            store.settings.paused
              ? t('AI_AGENT.CENTRAL.OVERVIEW.PAUSE_ON_HELP')
              : t('AI_AGENT.CENTRAL.OVERVIEW.PAUSE_OFF_HELP')
          }}
        </span>
      </span>
      <Switch
        :model-value="store.settings.paused"
        :aria-label="t('AI_AGENT.CENTRAL.CHANNELS.PAUSE')"
        @change="togglePause"
      />
    </section>

    <!-- Facts -->
    <dl
      class="grid grid-cols-2 gap-px m-0 overflow-hidden rounded-lg outline outline-1 -outline-offset-1 outline-n-weak bg-n-weak sm:grid-cols-3"
    >
      <div class="flex flex-col gap-1 p-3 bg-n-solid-1">
        <dt class="text-xs text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.OVERVIEW.STATE') }}
        </dt>
        <dd class="m-0 text-sm font-medium text-n-slate-12">
          {{
            agent.enabled
              ? t('AI_AGENT.CENTRAL.STATUS.ACTIVE')
              : t('AI_AGENT.CENTRAL.STATUS.PAUSED')
          }}
        </dd>
      </div>
      <div class="flex flex-col gap-1 p-3 bg-n-solid-1">
        <dt class="text-xs text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.OVERVIEW.MODE') }}
        </dt>
        <dd class="m-0 text-sm font-medium text-n-slate-12">
          {{ t(`AI_AGENT.CENTRAL.MODES.${channels[0]?.mode || 'off'}`) }}
        </dd>
      </div>
      <div class="flex flex-col gap-1 p-3 bg-n-solid-1">
        <dt class="text-xs text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.OVERVIEW.PROVIDER') }}
        </dt>
        <dd class="m-0 text-sm font-medium truncate text-n-slate-12">
          <span>{{
            store.provider.provider || t('AI_AGENT.CENTRAL.OVERVIEW.NONE')
          }}</span>
          <span v-if="store.provider.model" class="text-n-slate-10">
            {{
              t('AI_AGENT.CENTRAL.OVERVIEW.PROVIDER_MODEL', {
                model: store.provider.model,
              })
            }}
          </span>
        </dd>
      </div>
      <div class="flex flex-col gap-1 p-3 bg-n-solid-1">
        <dt class="text-xs text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.OVERVIEW.CHANNELS') }}
        </dt>
        <dd class="m-0 text-sm font-medium truncate text-n-slate-12">
          {{
            channels
              .map(c => c.inbox?.name)
              .filter(Boolean)
              .join(', ') || t('AI_AGENT.CENTRAL.OVERVIEW.NONE')
          }}
        </dd>
      </div>
      <div class="flex flex-col gap-1 p-3 bg-n-solid-1">
        <dt class="text-xs text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.OVERVIEW.EMOJIS') }}
        </dt>
        <dd class="m-0 text-sm font-medium text-n-slate-12">
          {{
            t(
              `AI_AGENT.STYLE.EMOJI_MODES.${agent.settings?.emojiMode || 'moderate'}`
            )
          }}
        </dd>
      </div>
      <div class="flex flex-col gap-1 p-3 bg-n-solid-1">
        <dt class="text-xs text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.OVERVIEW.CATALOG') }}
        </dt>
        <dd class="m-0 text-sm font-medium text-n-slate-12">
          {{
            agent.useCatalog
              ? t('AI_AGENT.CENTRAL.OVERVIEW.ON')
              : t('AI_AGENT.CENTRAL.OVERVIEW.OFF')
          }}
        </dd>
      </div>
    </dl>

    <!-- Attention -->
    <section v-if="attention.length" class="flex flex-col gap-2">
      <h2 class="m-0 text-sm font-semibold text-n-slate-12">
        {{ t('AI_AGENT.CENTRAL.OVERVIEW.ATTENTION_TITLE') }}
      </h2>
      <ul class="flex flex-col gap-1.5 m-0 list-none">
        <li v-for="item in attention" :key="item.key">
          <button
            type="button"
            class="flex items-center gap-2 w-full px-3 py-2 text-sm text-left rounded-lg bg-n-amber-2 text-n-amber-11 hover:bg-n-amber-3"
            @click="emit('go-to', item.to)"
          >
            <span class="i-lucide-alert-triangle size-4 shrink-0" />
            <span class="flex-1 min-w-0">{{ item.label }}</span>
            <span class="i-lucide-chevron-right size-4 shrink-0" />
          </button>
        </li>
      </ul>
    </section>

    <details class="border-y border-n-weak py-3">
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

    <!-- Immediate controls -->
    <section class="flex flex-wrap items-center gap-2">
      <Button
        v-if="agent.enabled"
        outline
        ruby
        icon="i-lucide-power-off"
        :label="t('AI_AGENT.ACTIVATE.OFF')"
        @click="toggleAgent"
      />
      <Button
        v-else
        icon="i-lucide-power"
        :label="t('AI_AGENT.CENTRAL.OVERVIEW.TURN_ON')"
        :disabled="!store.apiKeyConfigured"
        @click="toggleAgent"
      />
      <Button
        ghost
        slate
        :label="t('AI_AGENT.CENTRAL.OVERVIEW.TEST')"
        @click="emit('go-to', 'lab')"
      />
    </section>
  </div>
</template>
