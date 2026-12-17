<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useMapGetter } from 'dashboard/composables/store';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { formatDealValue } from 'dashboard/helper/crm/dealFormatters';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import { useSetupGuideProgress } from '../gettingStarted/useSetupGuideProgress';
import {
  isSetupReminderSnoozed,
  snoozeSetupReminder,
  useOpenSetupStep,
} from '../gettingStarted/setupReminder';
import { useHomeSummary, toBrowserLocale } from './useHomeSummary';
import HomeSetupCard from './components/HomeSetupCard.vue';
import HomeStatCard from './components/HomeStatCard.vue';
import HomeConversationsCard from './components/HomeConversationsCard.vue';
import HomeTasksCard from './components/HomeTasksCard.vue';
import HomePipelineCard from './components/HomePipelineCard.vue';
import HomeChannelsCard from './components/HomeChannelsCard.vue';
import HomeAiAgentCard from './components/HomeAiAgentCard.vue';

const { t, locale } = useI18n();
const { accountId, currentAccount } = useAccount();
const { isAdmin } = useAdmin();
const currentUser = useMapGetter('getCurrentUser');
const currentRole = useMapGetter('getCurrentRole');
const inboxes = useMapGetter('inboxes/getInboxes');
const isFeatureEnabledonAccount = useMapGetter(
  'accounts/isFeatureEnabledonAccount'
);
const pipelinesStore = useCrmPipelinesStore();

// Same gate as the CRM routes: the feature on, and an administrator or agent.
const canSeeCrm = computed(
  () =>
    isFeatureEnabledonAccount.value(
      accountId.value,
      FEATURE_FLAGS.CRM_PIPELINE
    ) && ['administrator', 'agent'].includes(currentRole.value)
);
const pipeline = computed(() =>
  canSeeCrm.value ? pipelinesStore.getDefaultPipeline : null
);
const pipelineId = computed(() => pipeline.value?.id || null);
const canSeePixSummary = computed(
  () =>
    isAdmin.value &&
    isFeatureEnabledonAccount.value(accountId.value, FEATURE_FLAGS.PIX) &&
    isFeatureEnabledonAccount.value(accountId.value, FEATURE_FLAGS.FINANCE)
);

const summary = useHomeSummary({ canSeeCrm, pipelineId });
const {
  isLoading,
  hasLoaded,
  conversationCounts,
  unattendedCount,
  recentConversations,
  tasks,
  taskLoadFailed,
  overdueTasks,
  dueTodayTasks,
  dealsSummary,
} = summary;

const setup = useSetupGuideProgress(currentAccount);
const openSetupStep = useOpenSetupStep(accountId, setup.statusFor);
const setupHidden = ref(isSetupReminderSnoozed(accountId.value));
const showSetupCard = computed(
  () =>
    isAdmin.value &&
    !setupHidden.value &&
    setup.progress.value.done < setup.progress.value.total &&
    setup.pendingSteps.value.length > 0
);
const hideSetupCard = () => {
  snoozeSetupReminder(accountId.value);
  setupHidden.value = true;
};

const route = name => ({ name, params: { accountId: accountId.value } });

const firstName = computed(
  () => (currentUser.value?.name || '').trim().split(/\s+/)[0]
);
const greeting = computed(() => {
  const hour = new Date().getHours();
  if (hour < 12) return t('HOME.GREETING.MORNING', { name: firstName.value });
  if (hour < 18) return t('HOME.GREETING.AFTERNOON', { name: firstName.value });
  return t('HOME.GREETING.EVENING', { name: firstName.value });
});
const today = computed(() => {
  const text = new Date().toLocaleDateString(toBrowserLocale(locale.value), {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
  });
  return text.charAt(0).toUpperCase() + text.slice(1);
});

const count = value => (value === null || value === undefined ? '—' : value);

// "What's happening": one line per thing that needs attention, in order of
// urgency, each linking to where it gets solved.
const insights = computed(() => {
  const items = [];
  const unassigned = conversationCounts.value?.unassigned_count || 0;
  if (!inboxes.value.length && isAdmin.value) {
    items.push({
      id: 'no-inbox',
      icon: 'i-lucide-plug',
      tone: 'amber',
      text: t('HOME.INSIGHTS.NO_INBOX'),
      to: route('settings_inbox_new'),
    });
  }
  if (!canSeeCrm.value && unattendedCount.value) {
    items.push({
      id: 'unattended',
      icon: 'i-lucide-message-circle-warning',
      tone: 'amber',
      text: t(
        'HOME.INSIGHTS.UNATTENDED',
        { count: unattendedCount.value },
        unattendedCount.value
      ),
      to: route('conversation_unattended'),
    });
  }
  if (unassigned) {
    items.push({
      id: 'unassigned',
      icon: 'i-lucide-user-round-x',
      tone: 'amber',
      text: t('HOME.INSIGHTS.UNASSIGNED', { count: unassigned }, unassigned),
      to: route('home'),
    });
  }
  if (dealsSummary.value?.openCount) {
    items.push({
      id: 'deals',
      icon: 'i-lucide-hand-coins',
      tone: 'teal',
      text: t(
        'HOME.INSIGHTS.OPEN_DEALS',
        {
          count: dealsSummary.value.openCount,
          value: formatDealValue(
            dealsSummary.value.openValue,
            dealsSummary.value.currency
          ),
        },
        dealsSummary.value.openCount
      ),
      to: route('crm_pipeline_index'),
    });
  }
  return items;
});

const INSIGHT_TONES = {
  blue: 'bg-n-blue-3 text-n-blue-11',
  teal: 'bg-n-teal-3 text-n-teal-11',
  amber: 'bg-n-amber-3 text-n-amber-11',
  ruby: 'bg-n-ruby-3 text-n-ruby-11',
};

const taskHelper = computed(() =>
  overdueTasks.value
    ? t('HOME.STATS.OVERDUE', { count: overdueTasks.value }, overdueTasks.value)
    : t('HOME.STATS.TASKS_HELPER')
);

const loadPipelines = async () => {
  try {
    await pipelinesStore.ensureLoaded();
  } catch {
    // Without pipelines the CRM card shows its "create a pipeline" state.
  }
};

// The account features and the user's role can arrive after the page mounts:
// load the CRM blocks as soon as they allow it.
watch(canSeeCrm, async (allowed, wasAllowed) => {
  if (!allowed || wasAllowed === undefined) return;
  await loadPipelines();
  summary.loadCrm();
});

onMounted(async () => {
  if (canSeeCrm.value) await loadPipelines();
  await Promise.allSettled([summary.load(), setup.refreshDetection()]);
});
</script>

<template>
  <section
    class="flex flex-col w-full h-full min-h-0 overflow-y-auto bg-n-surface-1"
  >
    <div class="w-full px-4 py-6 mx-auto space-y-6 max-w-7xl sm:px-6 lg:py-8">
      <header class="flex flex-wrap items-end justify-between gap-4">
        <div class="min-w-0">
          <p class="text-sm text-n-slate-11">{{ today }}</p>
          <h1 class="text-2xl font-semibold tracking-tight text-n-slate-12">
            {{ greeting }}
          </h1>
          <p class="text-sm text-n-slate-11">
            {{ t('HOME.SUBTITLE', { company: currentAccount?.name || '' }) }}
          </p>
        </div>
        <div class="flex items-center gap-2">
          <router-link
            :to="route('home')"
            class="inline-flex items-center h-9 gap-2 px-3 text-sm font-medium border rounded-lg border-n-weak text-n-slate-12 hover:bg-n-alpha-1"
          >
            <Icon icon="i-lucide-message-circle" class="size-4" />
            {{ t('HOME.ACTIONS.CONVERSATIONS') }}
          </router-link>
          <router-link
            v-if="canSeeCrm"
            :to="route('crm_pipeline_index')"
            class="inline-flex items-center h-9 gap-2 px-3 text-sm font-medium text-white rounded-lg bg-n-brand hover:brightness-110"
          >
            <Icon icon="i-lucide-kanban-square" class="size-4" />
            {{ t('HOME.ACTIONS.PIPELINE') }}
          </router-link>
        </div>
      </header>

      <HomeSetupCard
        v-if="showSetupCard"
        :progress="setup.progress.value"
        :next-steps="setup.pendingSteps.value.slice(0, 3)"
        :guide-to="route('setup_guide_index')"
        @open-step="openSetupStep"
        @hide="hideSetupCard"
      />

      <HomeAiAgentCard
        v-if="isAdmin && inboxes.length"
        :account-id="accountId"
      />

      <div
        v-if="isLoading && !hasLoaded"
        class="flex items-center justify-center py-20"
      >
        <Spinner />
      </div>

      <template v-else>
        <div class="grid gap-4 lg:grid-cols-5">
          <HomeTasksCard
            v-if="canSeeCrm"
            :key="accountId"
            class="lg:col-span-3"
            :tasks="tasks?.records"
            :account-id="accountId"
            :unattended-count="unattendedCount || 0"
            :load-failed="taskLoadFailed"
            @changed="summary.refreshAfterTaskChange"
            @retry="summary.loadTasks"
          />
          <HomeConversationsCard
            :class="canSeeCrm ? 'lg:col-span-2' : 'lg:col-span-3'"
            :conversations="recentConversations"
            :account-id="accountId"
            :has-inboxes="inboxes.length > 0"
            :is-admin="isAdmin"
          />
          <HomeChannelsCard
            v-if="!canSeeCrm"
            class="lg:col-span-2"
            :inboxes="inboxes"
            :account-id="accountId"
            :is-admin="isAdmin"
          />
        </div>

        <div class="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          <HomeStatCard
            :label="t('HOME.STATS.OPEN')"
            :value="count(conversationCounts?.all_count)"
            :helper="t('HOME.STATS.OPEN_HELPER')"
            icon="i-lucide-messages-square"
            :to="route('home')"
          />
          <HomeStatCard
            :label="t('HOME.STATS.MINE')"
            :value="count(conversationCounts?.mine_count)"
            :helper="t('HOME.STATS.MINE_HELPER')"
            icon="i-lucide-user-round-check"
            tone="teal"
            :to="route('home')"
          />
          <HomeStatCard
            :label="t('HOME.STATS.UNATTENDED')"
            :value="count(unattendedCount)"
            :helper="t('HOME.STATS.UNATTENDED_HELPER')"
            icon="i-lucide-message-circle-warning"
            :tone="unattendedCount ? 'amber' : 'blue'"
            :to="route('conversation_unattended')"
          />
          <HomeStatCard
            v-if="tasks"
            :label="t('HOME.STATS.TASKS')"
            :value="overdueTasks + dueTodayTasks"
            :helper="taskHelper"
            icon="i-lucide-list-checks"
            :tone="overdueTasks ? 'ruby' : 'blue'"
            :to="route('crm_tasks_index')"
          />
          <HomeStatCard
            v-else
            :label="t('HOME.STATS.UNASSIGNED')"
            :value="count(conversationCounts?.unassigned_count)"
            :helper="t('HOME.STATS.UNASSIGNED_HELPER')"
            icon="i-lucide-user-round-x"
            tone="amber"
            :to="route('home')"
          />
        </div>

        <section
          class="p-5 border rounded-2xl border-n-weak bg-n-solid-1"
          :aria-label="t('HOME.INSIGHTS.TITLE')"
        >
          <h2
            class="flex items-center gap-2 mb-3 text-sm font-medium text-n-slate-12"
          >
            <Icon icon="i-lucide-lightbulb" class="size-4 text-n-slate-11" />
            {{ t('HOME.INSIGHTS.TITLE') }}
          </h2>
          <ul
            v-if="insights.length"
            class="grid gap-2 list-none md:grid-cols-2"
          >
            <li v-for="item in insights" :key="item.id">
              <router-link
                :to="item.to"
                class="flex items-center gap-3 p-3 transition-colors rounded-xl bg-n-alpha-1 hover:bg-n-alpha-2"
              >
                <span
                  class="flex items-center justify-center rounded-lg size-8 shrink-0"
                  :class="INSIGHT_TONES[item.tone]"
                >
                  <Icon :icon="item.icon" class="size-4" />
                </span>
                <span class="flex-1 text-sm text-n-slate-12">{{
                  item.text
                }}</span>
                <Icon
                  icon="i-lucide-chevron-right"
                  class="size-4 text-n-slate-10"
                />
              </router-link>
            </li>
          </ul>
          <p v-else class="flex items-center gap-2 text-sm text-n-slate-11">
            <Icon icon="i-lucide-circle-check" class="size-4 text-n-teal-11" />
            {{ t('HOME.INSIGHTS.ALL_CLEAR') }}
          </p>
        </section>

        <div v-if="canSeeCrm" class="grid gap-4 lg:grid-cols-3">
          <HomePipelineCard
            class="lg:col-span-2"
            :summary="dealsSummary"
            :pipeline="pipeline"
            :account-id="accountId"
            :is-admin="isAdmin"
            :show-pix-summary="canSeePixSummary"
          />
          <HomeChannelsCard
            :inboxes="inboxes"
            :account-id="accountId"
            :is-admin="isAdmin"
          />
        </div>
      </template>
    </div>
  </section>
</template>
