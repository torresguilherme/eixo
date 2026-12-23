<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useMapGetter } from 'dashboard/composables/store';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useFinanceAccess } from 'dashboard/composables/useFinanceAccess';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import SkeletonBlock from 'dashboard/components-next/skeleton/SkeletonBlock.vue';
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
const { canViewFinance } = useFinanceAccess();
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
    canViewFinance.value &&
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
// Until the pipelines answer, the page can't tell "no pipeline yet" from
// "not loaded yet": it keeps the skeleton instead of telling someone who just
// created a pipeline that it doesn't exist.
const pipelinesReady = ref(false);
const loadPipelines = async () => {
  try {
    await pipelinesStore.ensureLoaded();
  } catch {
    // Without pipelines the CRM card shows its "create a pipeline" state.
  } finally {
    pipelinesReady.value = true;
  }
};
const isPageLoading = computed(
  () =>
    (isLoading.value && !hasLoaded.value) ||
    (canSeeCrm.value && !pipelinesReady.value)
);

// A new account has nothing to show in the tasks, conversations and stats
// blocks yet: the setup card goes first and the empty stats strip is left out,
// so the first screen leads to the first sale. Any activity brings the usual
// layout back.
const isGettingStarted = computed(
  () =>
    showSetupCard.value &&
    !isPageLoading.value &&
    !conversationCounts.value?.all_count &&
    !recentConversations.value?.length &&
    !tasks.value?.records?.length &&
    !dealsSummary.value?.totalCount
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

const todayLine = computed(() =>
  [
    today.value,
    // While the account loads there is no name yet: no "na  agora".
    currentAccount.value?.name
      ? t('HOME.SUBTITLE', { company: currentAccount.value.name })
      : '',
  ]
    .filter(Boolean)
    .join(' · ')
);

const count = value => (value === null || value === undefined ? '—' : value);

// "What needs your attention": only what no other block of the page already
// shows (the tasks card lists unanswered conversations, the pipeline card the
// open deals), so the same number is never repeated three times.
const insights = computed(() => {
  const items = [];
  const unassigned = conversationCounts.value?.unassigned_count || 0;
  // A missing channel is already offered by the conversations and channels
  // cards, so it is not repeated here.
  // Without the CRM the stats strip shows unassigned instead of tasks.
  if (unassigned && tasks.value) {
    items.push({
      id: 'unassigned',
      icon: 'i-lucide-user-round-x',
      tone: 'amber',
      text: t('HOME.INSIGHTS.UNASSIGNED', { count: unassigned }, unassigned),
      to: route('home'),
    });
  }
  return items;
});

// Only the icon carries the tone: no colored tiles (see DESIGN.md).
const INSIGHT_TONES = {
  blue: 'text-n-blue-11',
  teal: 'text-n-teal-11',
  amber: 'text-n-amber-11',
  ruby: 'text-n-ruby-11',
};

const taskHelper = computed(() =>
  overdueTasks.value
    ? t('HOME.STATS.OVERDUE', { count: overdueTasks.value }, overdueTasks.value)
    : t('HOME.STATS.TASKS_HELPER')
);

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
    <div
      class="w-full px-4 pt-5 pb-20 mx-auto space-y-4 md:pb-5 max-w-7xl sm:px-6"
    >
      <header class="flex flex-wrap items-center justify-between gap-3">
        <div class="min-w-0">
          <h1 class="mb-0 text-lg font-semibold text-n-slate-12">
            {{ greeting }}
          </h1>
          <p class="mb-0 text-sm text-n-slate-11">
            {{ todayLine }}
          </p>
        </div>
        <div class="flex items-center gap-2">
          <router-link
            :to="route('home')"
            class="inline-flex items-center h-8 gap-2 px-3 text-sm font-medium rounded-lg outline outline-1 -outline-offset-1 outline-n-weak text-n-slate-12 hover:bg-n-alpha-1"
          >
            <Icon icon="i-lucide-message-circle" class="size-4" />
            {{ t('HOME.ACTIONS.CONVERSATIONS') }}
          </router-link>
          <router-link
            v-if="canSeeCrm"
            :to="route('crm_pipeline_index')"
            class="inline-flex items-center h-8 gap-2 px-3 text-sm font-medium text-white rounded-lg bg-n-brand-solid hover:brightness-110"
          >
            <Icon icon="i-lucide-kanban-square" class="size-4" />
            {{ t('HOME.ACTIONS.PIPELINE') }}
          </router-link>
        </div>
      </header>

      <div
        v-if="isPageLoading"
        class="space-y-4"
        role="status"
        :aria-label="t('HOME.LOADING')"
      >
        <div class="grid gap-4 lg:grid-cols-5">
          <SkeletonBlock class="h-64 rounded-lg lg:col-span-3" />
          <SkeletonBlock class="h-64 rounded-lg lg:col-span-2" />
        </div>
        <SkeletonBlock class="h-20 rounded-lg" />
      </div>

      <template v-else>
        <HomeSetupCard
          v-if="isGettingStarted"
          :progress="setup.progress.value"
          :next-steps="setup.pendingSteps.value.slice(0, 3)"
          :guide-to="route('setup_guide_index')"
          @open-step="openSetupStep"
          @hide="hideSetupCard"
        />

        <!-- A starting account sees the pipeline before the empty task and
             conversation lists, in the DOM too, so keyboard and screen reader
             users meet the blocks in the order they are shown. -->
        <div
          v-if="canSeeCrm && isGettingStarted"
          class="grid items-start gap-4 lg:grid-cols-3"
        >
          <HomePipelineCard
            :class="inboxes.length ? 'lg:col-span-2' : 'lg:col-span-3'"
            :summary="dealsSummary"
            :pipeline="pipeline"
            :account-id="accountId"
            :is-admin="isAdmin"
            :show-pix-summary="canSeePixSummary"
          />
          <!-- Without channels the conversations card already offers to
               connect one: no second empty card saying the same. -->
          <HomeChannelsCard
            v-if="inboxes.length"
            :inboxes="inboxes"
            :account-id="accountId"
            :is-admin="isAdmin"
          />
        </div>

        <div class="grid items-start gap-4 lg:grid-cols-5">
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

        <div
          v-if="!isGettingStarted"
          class="grid grid-cols-2 overflow-hidden border rounded-lg lg:grid-cols-4 border-n-weak bg-n-solid-1 [&>*]:border-n-weak [&>*:nth-child(odd)]:border-e [&>*:nth-child(-n+2)]:border-b lg:[&>*]:!border-b-0 lg:[&>*:not(:last-child)]:border-e"
        >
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
            :tone="conversationCounts?.unassigned_count ? 'amber' : 'blue'"
            :to="route('home')"
          />
        </div>

        <section
          v-if="insights.length"
          class="border rounded-lg border-n-weak bg-n-solid-1"
          :aria-label="t('HOME.INSIGHTS.TITLE')"
        >
          <h2
            class="px-4 pt-3.5 pb-1 mb-0 text-sm font-semibold text-n-slate-12"
          >
            {{ t('HOME.INSIGHTS.TITLE') }}
          </h2>
          <ul class="flex flex-col py-1.5 m-0 list-none">
            <li v-for="item in insights" :key="item.id">
              <router-link
                :to="item.to"
                class="flex items-center gap-3 px-4 py-2 transition-colors hover:bg-n-alpha-1 focus-visible:outline focus-visible:outline-2 focus-visible:-outline-offset-2 focus-visible:outline-n-brand"
              >
                <Icon
                  :icon="item.icon"
                  class="size-4 shrink-0"
                  :class="INSIGHT_TONES[item.tone]"
                />
                <span class="flex-1 text-sm text-n-slate-12">
                  {{ item.text }}
                </span>
                <Icon
                  icon="i-lucide-chevron-right"
                  class="size-4 text-n-slate-9"
                />
              </router-link>
            </li>
          </ul>
        </section>

        <div
          v-if="canSeeCrm && !isGettingStarted"
          class="grid items-start gap-4 lg:grid-cols-3"
        >
          <HomePipelineCard
            :class="inboxes.length ? 'lg:col-span-2' : 'lg:col-span-3'"
            :summary="dealsSummary"
            :pipeline="pipeline"
            :account-id="accountId"
            :is-admin="isAdmin"
            :show-pix-summary="canSeePixSummary"
          />
          <!-- Without channels the conversations card already offers to
               connect one: no second empty card saying the same. -->
          <HomeChannelsCard
            v-if="inboxes.length"
            :inboxes="inboxes"
            :account-id="accountId"
            :is-admin="isAdmin"
          />
        </div>

        <div
          v-if="
            (showSetupCard && !isGettingStarted) || (isAdmin && inboxes.length)
          "
          class="grid items-start gap-4 lg:grid-cols-3"
        >
          <HomeSetupCard
            v-if="showSetupCard && !isGettingStarted"
            class="lg:col-span-2"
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
        </div>
      </template>
    </div>
  </section>
</template>
