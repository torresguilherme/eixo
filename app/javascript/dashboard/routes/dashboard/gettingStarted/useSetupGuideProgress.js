import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAlert } from 'dashboard/composables';
import { useStore } from 'dashboard/composables/store';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import { usePixChargesStore } from 'dashboard/stores/pix/charges';
import { SETUP_GUIDE_SECTIONS } from './setupGuideSteps';

// Auto-detection reads from stores the dashboard already loads elsewhere. It is
// best-effort: a step that can't be detected simply stays pending and the admin
// can mark it done or skip it.
const DETECTORS = {
  // The onboarding form already confirms the company, language and time zone,
  // so finishing it completes the profile; a website is optional.
  account: account =>
    Boolean(account) &&
    (!account.custom_attributes?.onboarding_step ||
      Boolean(account.custom_attributes?.website)),
  inboxes: (_account, store) =>
    Boolean(store.getters['inboxes/getInboxes']?.length),
  agents: (_account, store) =>
    (store.getters['agents/getAgents']?.length || 0) > 1,
  teams: (_account, store) => Boolean(store.getters['teams/getTeams']?.length),
  labels: (_account, store) =>
    Boolean(store.getters['labels/getLabels']?.length),
  portals: (_account, store) => (store.getters['portals/count'] || 0) > 0,
  pipelines: (_account, _store, crm) => Boolean(crm?.getPipelines?.length),
  aiAgent: (_account, _store, _crm, ai) => Boolean(ai?.getActiveAgents?.length),
  pixReceiver: (_account, _store, _crm, _ai, pix) =>
    Boolean(pix?.getReceiver?.configured),
  canned: (_account, store) =>
    Boolean(store.getters.getCannedResponses?.length),
};

// The CRM pipelines live in a Pinia store. Where Pinia isn't installed (the
// CRM module off, or a test harness) the CRM step just isn't auto-detected.
const usePipelinesIfAvailable = () => {
  try {
    return useCrmPipelinesStore();
  } catch {
    return null;
  }
};

// Same for the AI agent: without Pinia the step is simply not detected.
const useAiAgentsIfAvailable = () => {
  try {
    return useAiAgentsStore();
  } catch {
    return null;
  }
};

// And for the Pix receiver, read from the same store the Pix screen uses.
const usePixIfAvailable = () => {
  try {
    return usePixChargesStore();
  } catch {
    return null;
  }
};

// The router, when installed, tells which module each step opens and the
// feature flag that module needs.
const useRouterIfAvailable = () => {
  try {
    return useRouter() || null;
  } catch {
    return null;
  }
};

export function useSetupGuideProgress(
  account,
  allSections = SETUP_GUIDE_SECTIONS
) {
  const store = useStore();
  const router = useRouterIfAvailable();
  const pipelinesStore = usePipelinesIfAvailable();
  const aiAgentsStore = useAiAgentsIfAvailable();
  const pixStore = usePixIfAvailable();
  const { t } = useI18n();
  const isRefreshing = ref(false);

  // A step whose module is off for the account (its route's feature flag) or
  // that only applies in Brazil (Pix, on an account in another language) is
  // left out: the guide never sends the admin to a screen they can't open.
  const isAvailable = step => {
    if (step.brazilOnly && account.value?.locale !== 'pt_BR') return false;
    if (!router || !step.routeName) return true;
    let flag;
    try {
      flag = router.resolve({
        name: step.routeName,
        params: { accountId: account.value?.id || 0 },
      }).meta?.featureFlag;
    } catch {
      return true;
    }
    const isEnabled = store.getters['accounts/isFeatureEnabledonAccount'];
    return !flag || !isEnabled || isEnabled(account.value?.id, flag);
  };

  const sections = computed(() =>
    allSections
      .map(section => ({
        ...section,
        steps: section.steps.filter(isAvailable),
      }))
      .filter(section => section.steps.length)
  );

  const allSteps = computed(() =>
    sections.value.flatMap(section => section.steps)
  );

  const guideState = computed(
    () => account.value?.custom_attributes?.setup_guide || {}
  );
  const configured = computed(() => guideState.value.configured || []);
  const skipped = computed(() => guideState.value.skipped || []);

  const isDetected = id => {
    const step = allSteps.value.find(item => item.id === id);
    const detector = step?.detect && DETECTORS[step.detect];
    return detector
      ? detector(account.value, store, pipelinesStore, aiAgentsStore, pixStore)
      : false;
  };

  const statusFor = id => {
    if (configured.value.includes(id) || isDetected(id)) return 'done';
    if (skipped.value.includes(id)) return 'skipped';
    return 'pending';
  };

  const progress = computed(() => {
    const done = allSteps.value.filter(step => statusFor(step.id) === 'done');
    return { done: done.length, total: allSteps.value.length };
  });

  // Steps still to do (not done, not skipped), essential ones first, keeping
  // the guide order otherwise.
  const pendingSteps = computed(() =>
    allSteps.value
      .filter(step => statusFor(step.id) === 'pending')
      .sort(
        (a, b) => Number(Boolean(b.essential)) - Number(Boolean(a.essential))
      )
  );

  const pendingEssentialSteps = computed(() =>
    pendingSteps.value.filter(step => step.essential)
  );

  const refreshDetection = async () => {
    isRefreshing.value = true;
    try {
      await Promise.allSettled([
        store.dispatch('inboxes/get'),
        store.dispatch('agents/get'),
        store.dispatch('teams/get'),
        store.dispatch('labels/get'),
        store.dispatch('portals/index'),
        pipelinesStore?.ensureLoaded(),
        // The AI agent API is for administrators; an agent's home would
        // only collect a 401 in the console.
        store.getters.getCurrentRole === 'administrator'
          ? aiAgentsStore?.fetch()
          : null,
        pixStore && !pixStore.getReceiver?.configured
          ? pixStore.fetchReceiver()
          : null,
        store.dispatch('getCannedResponse'),
      ]);
    } finally {
      isRefreshing.value = false;
    }
  };

  const setStatus = async (id, status) => {
    try {
      await store.dispatch('accounts/updateSetupGuide', {
        step_id: id,
        status,
      });
    } catch {
      useAlert(t('SETUP_GUIDE.ERROR'));
    }
  };

  const toggleStep = id =>
    setStatus(id, statusFor(id) === 'skipped' ? 'pending' : 'skipped');

  const markConfigured = id =>
    setStatus(id, statusFor(id) === 'done' ? 'pending' : 'configured');

  return {
    sections,
    isRefreshing,
    statusFor,
    isDetected,
    progress,
    pendingSteps,
    pendingEssentialSteps,
    refreshDetection,
    toggleStep,
    markConfigured,
  };
}
