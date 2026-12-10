import { mount } from '@vue/test-utils';
import TaskList from '../tasks/TaskList.vue';

vi.mock('dashboard/composables/useAccount', () => ({
  useAccount: () => ({
    accountScopedRoute: (name, params) => ({ name, params }),
  }),
}));
vi.mock('vue-i18n', () => ({
  useI18n: () => ({
    t: (key, params) =>
      params ? `${key}:${Object.values(params).join(',')}` : key,
  }),
}));

const mountList = tasks =>
  mount(TaskList, {
    props: { tasks },
    global: {
      stubs: {
        RouterLink: { template: '<a><slot /></a>' },
        ConfirmButton: true,
      },
    },
  });

describe('TaskList', () => {
  const task = {
    id: 1,
    title: 'Ligar para Maria',
    dueAt: 1765375200,
    overdue: true,
    deal: { id: 4, name: 'Implante' },
    dealId: 4,
    assignee: { name: 'Carla' },
  };

  it('flags overdue tasks and shows the deal and assignee', () => {
    const wrapper = mountList([task]);

    expect(wrapper.text()).toContain('Ligar para Maria');
    expect(wrapper.find('[data-test="crm-task-due"]').text()).toContain(
      'CRM.TASKS.OVERDUE'
    );
    expect(wrapper.text()).toContain('Implante');
    expect(wrapper.text()).toContain('Carla');
  });

  it('emits toggle when the checkbox is clicked', async () => {
    const wrapper = mountList([task]);

    await wrapper.find('[data-test="crm-task-toggle"]').trigger('click');

    expect(wrapper.emitted('toggle')[0]).toEqual([task]);
  });

  it('strikes through completed tasks', () => {
    const wrapper = mountList([
      { ...task, overdue: false, completedAt: 1765375300 },
    ]);

    expect(wrapper.find('.line-through').exists()).toBe(true);
    expect(wrapper.find('[data-test="crm-task-due"]').text()).toContain(
      'CRM.TASKS.COMPLETED_AT'
    );
  });
});
