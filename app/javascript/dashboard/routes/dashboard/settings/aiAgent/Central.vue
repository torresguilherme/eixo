<script setup>
import { ref, computed, onMounted, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useAlert } from 'dashboard/composables';
import { useMapGetter, useStore } from 'dashboard/composables/store';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import VerticalTabs from 'dashboard/components-next/vertical-tabs/VerticalTabs.vue';
import AgentSwitcher from './components/AgentSwitcher.vue';
import PublishBar from './components/PublishBar.vue';
import Onboarding from './components/Onboarding.vue';
import Overview from './sections/Overview.vue';
import Behavior from './sections/Behavior.vue';
import Knowledge from './sections/Knowledge.vue';
import Channels from './sections/Channels.vue';
import Lab from './sections/Lab.vue';
import Activity from './sections/Activity.vue';
import { agentInboxes, newAgent, withEmojiMode } from './aiAgentDefaults';

const { t } = useI18n();
const route = useRoute();
const router = useRouter();
const store = useAiAgentsStore();
const { currentAccount, accountScopedRoute } = useAccount();
const globalStore = useStore();
const allInboxes = useMapGetter('inboxes/getInboxes');

const inboxes = computed(() => agentInboxes(allInboxes.value));
const loading = ref(true);
const activeTab = ref('overview');

const tabs = computed(() => [
  {
    id: 'overview',
    label: t('AI_AGENT.CENTRAL.TABS.OVERVIEW'),
    icon: 'i-lucide-home',
  },
  {
    id: 'behavior',
    label: t('AI_AGENT.CENTRAL.TABS.BEHAVIOR'),
    icon: 'i-lucide-sliders-horizontal',
  },
  {
    id: 'knowledge',
    label: t('AI_AGENT.CENTRAL.TABS.KNOWLEDGE'),
    icon: 'i-lucide-book-open',
  },
  {
    id: 'channels',
    label: t('AI_AGENT.CENTRAL.TABS.CHANNELS'),
    icon: 'i-lucide-radio',
  },
  {
    id: 'lab',
    label: t('AI_AGENT.CENTRAL.TABS.LAB'),
    icon: 'i-lucide-flask-conical',
  },
  {
    id: 'activity',
    label: t('AI_AGENT.CENTRAL.TABS.ACTIVITY'),
    icon: 'i-lucide-history',
  },
]);

const selectedId = computed(() => {
  const fromQuery = Number(route.query.agentId);
  if (store.getAgents.some(agent => agent.id === fromQuery)) return fromQuery;
  return store.getAgents[0]?.id || null;
});

const selectedAgent = computed(
  () => store.getAgents.find(agent => agent.id === selectedId.value) || null
);

// The form of the selected agent, kept for the Behavior section (draft editing).
const form = ref(null);

const loadForm = agent => {
  form.value = agent
    ? {
        ...agent,
        settings: {
          ...newAgent(t, currentAccount.value, null).settings,
          ...withEmojiMode(agent.settings || {}),
        },
      }
    : null;
};

const switchAgent = id => {
  router.replace({ query: { ...route.query, agentId: id } });
};

const switchTab = id => {
  activeTab.value = id;
  router.replace({ query: { ...route.query, tab: id } });
};

const onboarding = ref(null);
const openOnboarding = () => onboarding.value?.open();

const publishBar = ref(null);

const onDraftSaved = () => publishBar.value?.reload();

const onCreated = created => {
  switchAgent(created.id);
  loadForm(created);
};

onMounted(async () => {
  try {
    // The central is a full-width module page outside the settings layout, so
    // it loads the inboxes itself: the channels section and the empty state
    // both depend on them.
    await Promise.all([
      store.fetch(),
      store.fetchSettings(),
      globalStore.dispatch('inboxes/get'),
    ]);
    if (route.query.tab && tabs.value.some(tab => tab.id === route.query.tab)) {
      activeTab.value = route.query.tab;
    }
    loadForm(selectedAgent.value);
  } catch (error) {
    useAlert(error.message);
  } finally {
    loading.value = false;
  }
});

watch(selectedId, () => loadForm(selectedAgent.value));

watch(
  () => store.getAgents.length,
  () => {
    if (!selectedId.value && store.getAgents.length) {
      loadForm(store.getAgents[0]);
    }
  }
);
</script>

<template>
  <ModulePageLayout
    :title="t('AI_AGENT.CENTRAL.TITLE')"
    :subtitle="t('AI_AGENT.CENTRAL.SUBTITLE')"
  >
    <template #actions>
      <Button
        v-if="!inboxes.length"
        :label="t('AI_AGENT.NO_INBOX.ACTION')"
        icon="i-lucide-plus"
        @click="router.push(accountScopedRoute('settings_inbox_new'))"
      />
      <Button
        v-else
        :label="t('AI_AGENT.CENTRAL.NEW_AGENT')"
        icon="i-lucide-plus"
        @click="openOnboarding"
      />
    </template>

    <div v-if="loading" class="p-6">
      <span class="text-sm text-n-slate-11">{{
        t('AI_AGENT.CENTRAL.LOADING')
      }}</span>
    </div>

    <div
      v-else-if="!inboxes.length"
      class="flex flex-col items-center gap-3 px-6 py-16 text-center"
    >
      <span class="i-lucide-inbox size-8 text-n-slate-10" />
      <h3 class="text-base font-semibold text-n-slate-12">
        {{ t('AI_AGENT.NO_INBOX.TITLE') }}
      </h3>
      <p class="max-w-md text-sm text-n-slate-11">
        {{ t('AI_AGENT.NO_INBOX.DESCRIPTION') }}
      </p>
    </div>

    <div v-else class="flex flex-col gap-4 p-4 sm:p-6">
      <AgentSwitcher
        :agents="store.getAgents"
        :inboxes="inboxes"
        :selected-id="selectedId"
        @select="switchAgent"
      />

      <PublishBar
        v-if="selectedAgent"
        ref="publishBar"
        :agent="selectedAgent"
        @published="loadForm(selectedAgent)"
      />

      <VerticalTabs
        v-if="selectedAgent"
        v-model="activeTab"
        :tabs="tabs"
        @update:model-value="switchTab"
      >
        <template #overview>
          <Overview
            :agent="selectedAgent"
            :inboxes="inboxes"
            @go-to="switchTab"
          />
        </template>
        <template #behavior>
          <Behavior
            v-model="form"
            :agent="selectedAgent"
            @draft-saved="onDraftSaved"
          />
        </template>
        <template #knowledge>
          <Knowledge :agent="selectedAgent" />
        </template>
        <template #channels>
          <Channels :agent="selectedAgent" :inboxes="inboxes" />
        </template>
        <template #lab>
          <Lab :agent="selectedAgent" />
        </template>
        <template #activity>
          <Activity :agent="selectedAgent" />
        </template>
      </VerticalTabs>

      <div
        v-else
        class="flex flex-col items-center gap-3 px-6 py-16 text-center"
      >
        <h3 class="text-base font-semibold text-n-slate-12">
          {{ t('AI_AGENT.CENTRAL.NO_AGENT.TITLE') }}
        </h3>
        <p class="max-w-md text-sm text-n-slate-11">
          {{ t('AI_AGENT.CENTRAL.NO_AGENT.DESCRIPTION') }}
        </p>
        <Button
          :label="t('AI_AGENT.CENTRAL.NEW_AGENT')"
          icon="i-lucide-plus"
          @click="openOnboarding"
        />
      </div>
    </div>

    <Onboarding
      v-if="inboxes.length"
      ref="onboarding"
      :inboxes="inboxes"
      @created="onCreated"
    />
  </ModulePageLayout>
</template>
