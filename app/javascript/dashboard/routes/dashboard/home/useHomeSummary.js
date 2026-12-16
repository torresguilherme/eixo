import { computed, ref } from 'vue';
import camelcaseKeys from 'camelcase-keys';
import ConversationAPI from 'dashboard/api/inbox/conversation';
import CrmTasksAPI from 'dashboard/api/crm/tasks';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';

const RECENT_CONVERSATIONS = 5;
const UPCOMING_TASKS = 5;

// vue-i18n uses pt_BR; Intl expects pt-BR.
export const toBrowserLocale = locale =>
  String(locale || '').replace('_', '-') || undefined;

const settledValue = result =>
  result.status === 'fulfilled' ? result.value : null;

// Everything the home page shows, read from APIs the dashboard already uses.
// Each block loads on its own: a block the user can't see (no CRM access, CRM
// turned off) comes back as null and its card is hidden, without failing the
// rest of the page.
export function useHomeSummary({ canSeeCrm, pipelineId }) {
  const isLoading = ref(false);
  const hasLoaded = ref(false);
  const conversationCounts = ref(null);
  const unattendedCount = ref(null);
  const recentConversations = ref([]);
  const tasks = ref(null);
  const taskLoadFailed = ref(false);
  const { run: runTaskRequest, abort: abortTaskRequest } =
    useAbortableRequest();
  const dealsSummary = ref(null);

  const fetchConversationCounts = async () => {
    const { data } = await ConversationAPI.meta({
      status: 'open',
      assigneeType: 'all',
    });
    return data.meta;
  };

  const fetchUnattendedCount = async () => {
    const { data } = await ConversationAPI.meta({
      status: 'open',
      assigneeType: 'all',
      conversationType: 'unattended',
    });
    return data.meta?.all_count ?? null;
  };

  const fetchRecentConversations = async () => {
    const { data } = await ConversationAPI.get({
      status: 'open',
      assigneeType: 'all',
      page: 1,
      sortBy: 'last_activity_at_desc',
    });
    return (data.data?.payload || []).slice(0, RECENT_CONVERSATIONS);
  };

  const fetchTasks = async signal => {
    const { data } = await CrmTasksAPI.get(
      { mine: true, status: 'open', due: 'through_today' },
      { signal }
    );
    return camelcaseKeys(
      {
        meta: data.meta || {},
        records: (data.payload || []).slice(0, UPCOMING_TASKS),
      },
      { deep: true }
    );
  };

  const loadTasks = async () => {
    taskLoadFailed.value = false;
    if (!canSeeCrm.value) {
      abortTaskRequest();
      tasks.value = null;
      return;
    }
    try {
      const result = await runTaskRequest(fetchTasks);
      if (result && canSeeCrm.value) tasks.value = result;
    } catch {
      taskLoadFailed.value = true;
    }
  };

  const refreshAfterTaskChange = async id => {
    if (tasks.value) {
      tasks.value.records = tasks.value.records.filter(task => task.id !== id);
    }
    await loadTasks();
  };

  const fetchDealsSummary = async () => {
    const params = pipelineId.value ? { pipeline_id: pipelineId.value } : {};
    const { data } = await CrmDealsAPI.summary(params);
    return camelcaseKeys(data.payload || {}, { deep: true });
  };

  const loadConversations = async () => {
    const results = await Promise.allSettled([
      fetchConversationCounts(),
      fetchUnattendedCount(),
      fetchRecentConversations(),
    ]);
    [
      conversationCounts.value,
      unattendedCount.value,
      recentConversations.value,
    ] = results.map(settledValue);
    recentConversations.value ||= [];
  };

  // The CRM blocks load separately: the account's features and the user's
  // role can arrive after the page mounts, and the page calls this again
  // once they allow the CRM.
  const loadCrm = async () => {
    if (!canSeeCrm.value) {
      await loadTasks();
      dealsSummary.value = null;
      return;
    }
    const [, result] = await Promise.allSettled([
      loadTasks(),
      fetchDealsSummary(),
    ]);
    dealsSummary.value = settledValue(result);
  };

  const load = async () => {
    isLoading.value = true;
    await Promise.allSettled([loadConversations(), loadCrm()]);
    isLoading.value = false;
    hasLoaded.value = true;
  };

  const overdueTasks = computed(() => tasks.value?.meta?.mineOverdue || 0);
  const dueTodayTasks = computed(() => tasks.value?.meta?.mineDueToday || 0);

  return {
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
    load,
    loadCrm,
    loadTasks,
    refreshAfterTaskChange,
  };
}
