import { flushPromises, mount } from '@vue/test-utils';
import { createPinia } from 'pinia';
import { withFullI18n } from 'test-i18n';
import CrmTasksAPI from 'dashboard/api/crm/tasks';
import { useCrmTasksStore } from 'dashboard/stores/crm/tasks';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import DealNextStep from '../deal-detail/DealNextStep.vue';

withFullI18n();
vi.mock('dashboard/api/crm/tasks', () => ({ default: { get: vi.fn() } }));

it('completes a task in the preview and refreshes the next step on its card', async () => {
  const pinia = createPinia();
  const deals = useCrmDealsStore(pinia);
  const tasks = useCrmTasksStore(pinia);
  deals.records = [{ id: 10, boardInsights: { stageEnteredAt: 123 } }];
  const first = { id: 2, due_at: 1704067200, title: 'Send quote' };
  const next = { id: 3, due_at: 1704070800, title: 'Call back' };
  CrmTasksAPI.get
    .mockResolvedValueOnce({
      data: { payload: [first, next], meta: { count: 2 } },
    })
    .mockResolvedValueOnce({ data: { payload: [next], meta: { count: 1 } } });
  vi.spyOn(tasks, 'save').mockResolvedValue({ id: 2, completedAt: 1704067200 });

  const wrapper = mount(DealNextStep, {
    props: { dealId: 10 },
    global: { plugins: [pinia] },
  });
  await flushPromises();
  await wrapper.get('button').trigger('click');
  await flushPromises();

  expect(tasks.save).toHaveBeenCalledWith({ id: 2, completed: true });
  expect(wrapper.text()).toContain('Call back');
  expect(deals.getDealById(10).boardInsights).toMatchObject({
    nextTaskTitle: 'Call back',
    nextTaskDueAt: next.due_at,
    openTasksCount: 1,
    stageEnteredAt: 123,
  });
});
