import { mount } from '@vue/test-utils';
import TaskForm from '../tasks/TaskForm.vue';

vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));

const mountForm = props =>
  mount(TaskForm, {
    props,
    global: { stubs: { RelationSelect: true } },
  });

describe('TaskForm', () => {
  it('does not submit without a title', async () => {
    const wrapper = mountForm({});

    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
  });

  it('creates the task on the given deal with a default due date', async () => {
    const wrapper = mountForm({ dealId: 4 });

    await wrapper.find('input').setValue('Enviar orçamento');
    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload).toMatchObject({ title: 'Enviar orçamento', dealId: 4 });
    expect(new Date(payload.dueAt).getHours()).toBe(9);
  });

  it('edits an existing task without moving it to another deal', async () => {
    const wrapper = mountForm({
      dealId: 4,
      task: { id: 7, title: 'Ligar', dueAt: 1765375200, assigneeId: 3 },
    });

    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload).toMatchObject({ id: 7, title: 'Ligar', assigneeId: 3 });
    expect(payload.dealId).toBeUndefined();
  });
});
