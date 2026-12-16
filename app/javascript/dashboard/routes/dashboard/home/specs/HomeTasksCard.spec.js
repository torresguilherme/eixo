import { flushPromises, mount, RouterLinkStub } from '@vue/test-utils';
import { createPinia } from 'pinia';
import { withFullI18n } from 'test-i18n';
import { useCrmTasksStore } from 'dashboard/stores/crm/tasks';
import HomeTasksCard from '../components/HomeTasksCard.vue';

withFullI18n();
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));

const task = {
  id: 7,
  dealId: 9,
  title: 'Confirm delivery',
  dueAt: 1704085200,
  overdue: true,
};

it('opens the exact deal and reschedules its task without leaving the work queue', async () => {
  const pinia = createPinia();
  const store = useCrmTasksStore(pinia);
  vi.spyOn(store, 'save').mockResolvedValue({ ...task });
  const wrapper = mount(HomeTasksCard, {
    props: { tasks: [task], accountId: 1 },
    global: { plugins: [pinia], stubs: { RouterLink: RouterLinkStub } },
  });

  const dealLink = wrapper
    .findAllComponents(RouterLinkStub)
    .find(link => link.props('to').name === 'crm_deal_detail_index');
  expect(dealLink.props('to')).toMatchObject({
    params: { dealId: 9 },
    query: { tab: 'tasks' },
  });

  await wrapper
    .get('[aria-label="Reschedule Confirm delivery"]')
    .trigger('click');
  const date = '2026-12-18T09:00';
  await wrapper.get('input[type="datetime-local"]').setValue(date);
  await wrapper.get('form').trigger('submit');
  await flushPromises();

  expect(store.save).toHaveBeenCalledWith({
    id: 7,
    dueAt: new Date(date).toISOString(),
  });
  expect(wrapper.emitted('changed')).toEqual([[7]]);
});
