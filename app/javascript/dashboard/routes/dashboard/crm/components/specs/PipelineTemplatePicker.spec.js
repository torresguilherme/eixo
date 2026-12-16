import { mount, flushPromises } from '@vue/test-utils';
import PipelineTemplatePicker from '../PipelineTemplatePicker.vue';

const create = vi.fn();
const createStage = vi.fn();

vi.mock('dashboard/stores/crm/pipelines', () => ({
  useCrmPipelinesStore: () => ({ create, createStage }),
}));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
vi.mock('vue-i18n', () => ({
  useI18n: () => ({
    t: (key, params) =>
      params ? `${key}:${Object.values(params).join(',')}` : key,
  }),
}));

const mountPicker = props =>
  mount(PipelineTemplatePicker, {
    props: { isAdmin: true, ...props },
    global: {
      stubs: {
        Button: {
          props: ['label'],
          emits: ['click'],
          template: '<button @click="$emit(\'click\')">{{ label }}</button>',
        },
      },
    },
  });

describe('PipelineTemplatePicker', () => {
  beforeEach(() => {
    create.mockReset();
    createStage.mockReset();
  });

  it('creates a new pipeline when there is none', async () => {
    create.mockResolvedValue({ id: 9 });
    const wrapper = mountPicker();
    expect(wrapper.text()).toContain('CRM.TEMPLATES.TITLE');
    await wrapper.findAll('button')[0].trigger('click');
    await flushPromises();
    expect(create).toHaveBeenCalledTimes(1);
    expect(createStage).not.toHaveBeenCalled();
    expect(wrapper.emitted('created')[0][0]).toEqual({ id: 9 });
  });

  it('adds the template stages, in order, to a pipeline without stages', async () => {
    const pipeline = { id: 3, name: 'teste', pipelineStages: [] };
    createStage.mockImplementation(async () => ({ ...pipeline, filled: 1 }));
    const wrapper = mountPicker({ pipeline });
    expect(wrapper.text()).toContain('CRM.TEMPLATES.NO_STAGES_TITLE:teste');
    expect(wrapper.text()).toContain('CRM.TEMPLATES.USE_STAGES');

    await wrapper.findAll('button')[0].trigger('click');
    await flushPromises();

    expect(create).not.toHaveBeenCalled();
    // The first template (sales) has 5 open stages plus won and lost.
    expect(createStage).toHaveBeenCalledTimes(7);
    const positions = createStage.mock.calls.map(([, form]) => form.position);
    expect(positions).toEqual([0, 1, 2, 3, 4, 5, 6]);
    expect(createStage.mock.calls.every(([id]) => id === 3)).toBe(true);
    expect(createStage.mock.calls[5][1].stageType).toBe('won');
    expect(wrapper.emitted('created')[0][0]).toMatchObject({ id: 3 });
  });
});
