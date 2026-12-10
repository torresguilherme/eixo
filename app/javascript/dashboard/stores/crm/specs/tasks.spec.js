import { setActivePinia, createPinia } from 'pinia';
import CrmTasksAPI from 'dashboard/api/crm/tasks';
import { useCrmTasksStore } from '../tasks';

vi.mock('dashboard/api/crm/tasks', () => ({
  default: { get: vi.fn(), create: vi.fn(), update: vi.fn(), delete: vi.fn() },
}));

vi.mock('dashboard/store/utils/api', () => ({
  throwErrorMessage: vi.fn(error => {
    throw new Error(error?.message || 'error');
  }),
}));

describe('crm tasks store', () => {
  let store;

  beforeEach(() => {
    setActivePinia(createPinia());
    store = useCrmTasksStore();
    CrmTasksAPI.get.mockResolvedValue({
      data: { payload: [], meta: { mine_overdue: 2, mine_due_today: 1 } },
    });
  });

  it('loads tasks and the counts behind the badge', async () => {
    CrmTasksAPI.get.mockResolvedValue({
      data: {
        payload: [{ id: 1, title: 'Ligar', due_at: 10, deal_id: 4 }],
        meta: { count: 1, mine_overdue: 2, mine_due_today: 1 },
      },
    });

    await store.get({ mine: true });

    expect(CrmTasksAPI.get).toHaveBeenCalledWith({ mine: true });
    expect(store.getTasks[0]).toMatchObject({ title: 'Ligar', dealId: 4 });
    expect(store.getAttentionCount).toBe(3);
  });

  it('sends only the fields being changed, in API shape', async () => {
    CrmTasksAPI.update.mockResolvedValue({
      data: {
        payload: { id: 5, title: 'Ligar', completed_at: 20, due_at: 10 },
      },
    });

    await store.setCompleted(5, true);

    expect(CrmTasksAPI.update).toHaveBeenCalledWith(5, {
      crm_task: { completed: true },
    });
    expect(store.getTasks[0].completedAt).toBe(20);
  });

  it('creates a task on a deal', async () => {
    CrmTasksAPI.create.mockResolvedValue({
      data: { payload: { id: 9, title: 'Enviar proposta', due_at: 10 } },
    });

    await store.save({ title: 'Enviar proposta', dueAt: 'x', dealId: 4 });

    expect(CrmTasksAPI.create).toHaveBeenCalledWith({
      crm_task: { title: 'Enviar proposta', due_at: 'x', deal_id: 4 },
    });
  });

  it('keeps open tasks before completed ones, by due date', () => {
    store.upsert({ id: 1, dueAt: 30, completedAt: null });
    store.upsert({ id: 2, dueAt: 10, completedAt: 5 });
    store.upsert({ id: 3, dueAt: 20, completedAt: null });

    expect(store.getTasks.map(task => task.id)).toEqual([3, 1, 2]);
  });
});
