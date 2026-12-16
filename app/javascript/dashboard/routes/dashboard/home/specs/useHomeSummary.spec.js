import { ref } from 'vue';
import ConversationAPI from 'dashboard/api/inbox/conversation';
import CrmTasksAPI from 'dashboard/api/crm/tasks';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import { useHomeSummary, toBrowserLocale } from '../useHomeSummary';

vi.mock('dashboard/api/inbox/conversation', () => ({
  default: { meta: vi.fn(), get: vi.fn() },
}));
vi.mock('dashboard/api/crm/tasks', () => ({ default: { get: vi.fn() } }));
vi.mock('dashboard/api/crm/deals', () => ({ default: { summary: vi.fn() } }));

const conversations = Array.from({ length: 8 }, (_, id) => ({ id }));

const stubConversations = () => {
  ConversationAPI.meta.mockImplementation(({ conversationType }) =>
    Promise.resolve({
      data: {
        meta: conversationType
          ? { all_count: 2 }
          : { all_count: 7, mine_count: 3, unassigned_count: 4 },
      },
    })
  );
  ConversationAPI.get.mockResolvedValue({
    data: { data: { payload: conversations } },
  });
};

describe('useHomeSummary', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    stubConversations();
    CrmTasksAPI.get.mockResolvedValue({
      data: {
        meta: { mine_overdue: 1, mine_due_today: 2 },
        payload: [{ id: 1, due_at: 10 }],
      },
    });
    CrmDealsAPI.summary.mockResolvedValue({
      data: { payload: { open_count: 3, open_value: 900 } },
    });
  });

  it('reads the open conversations, the unattended count and the latest five', async () => {
    const summary = useHomeSummary({
      canSeeCrm: ref(false),
      pipelineId: ref(null),
    });
    await summary.load();

    expect(summary.conversationCounts.value.mine_count).toBe(3);
    expect(summary.unattendedCount.value).toBe(2);
    expect(summary.recentConversations.value).toHaveLength(5);
    expect(summary.hasLoaded.value).toBe(true);
  });

  it('leaves the CRM out when the user cannot see it', async () => {
    const summary = useHomeSummary({
      canSeeCrm: ref(false),
      pipelineId: ref(null),
    });
    await summary.load();

    expect(CrmTasksAPI.get).not.toHaveBeenCalled();
    expect(CrmDealsAPI.summary).not.toHaveBeenCalled();
    expect(summary.tasks.value).toBeNull();
  });

  it('loads my open tasks and the default pipeline summary', async () => {
    const summary = useHomeSummary({
      canSeeCrm: ref(true),
      pipelineId: ref(5),
    });
    await summary.load();

    expect(CrmTasksAPI.get).toHaveBeenCalledWith(
      { mine: true, status: 'open', due: 'through_today' },
      { signal: expect.any(AbortSignal) }
    );
    expect(CrmDealsAPI.summary).toHaveBeenCalledWith({ pipeline_id: 5 });
    expect(summary.overdueTasks.value).toBe(1);
    expect(summary.dueTodayTasks.value).toBe(2);
    expect(summary.tasks.value.records[0].dueAt).toBe(10);
    expect(summary.dealsSummary.value.openValue).toBe(900);
  });

  it('removes a changed task even when the list refresh fails, then reloads the next task', async () => {
    const summary = useHomeSummary({
      canSeeCrm: ref(true),
      pipelineId: ref(null),
    });
    await summary.loadTasks();
    CrmTasksAPI.get.mockRejectedValueOnce(new Error('offline'));
    await summary.refreshAfterTaskChange(1);

    expect(summary.tasks.value.records).toEqual([]);
    expect(summary.taskLoadFailed.value).toBe(true);

    CrmTasksAPI.get.mockResolvedValueOnce({
      data: { payload: [{ id: 2, due_at: 20 }] },
    });
    await summary.loadTasks();
    expect(summary.tasks.value.records).toEqual([{ id: 2, dueAt: 20 }]);
    expect(summary.taskLoadFailed.value).toBe(false);
  });

  it('keeps the rest of the page when one block fails', async () => {
    CrmDealsAPI.summary.mockRejectedValue(new Error('forbidden'));
    ConversationAPI.get.mockRejectedValue(new Error('offline'));
    const summary = useHomeSummary({
      canSeeCrm: ref(true),
      pipelineId: ref(null),
    });
    await summary.load();

    expect(summary.dealsSummary.value).toBeNull();
    expect(summary.recentConversations.value).toEqual([]);
    expect(summary.tasks.value).not.toBeNull();
    expect(summary.conversationCounts.value.all_count).toBe(7);
  });
});

describe('toBrowserLocale', () => {
  it('turns the vue-i18n locale into one Intl understands', () => {
    expect(toBrowserLocale('pt_BR')).toBe('pt-BR');
    expect(toBrowserLocale('en')).toBe('en');
    expect(toBrowserLocale('')).toBeUndefined();
  });
});
