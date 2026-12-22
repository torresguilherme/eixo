import { mount, flushPromises } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import { useAlert } from 'dashboard/composables';
import RelationSelect from '../RelationSelect.vue';

withFullI18n();

const loadOptions = vi.fn();
const createOption = vi.fn();

vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
vi.mock('dashboard/composables/crm/useCrmRelationOptions', async () => {
  const { ref } = await import('vue');
  return {
    useCrmRelationOptions: () => ({
      uiFlags: ref({ contact: false, company: false, assignee: false }),
      loadOptions,
      createOption,
    }),
  };
});

const ComboBoxStub = {
  name: 'ComboBox',
  props: ['options', 'modelValue'],
  emits: ['search', 'update:modelValue'],
  template: '<div />',
};

const mountSelect = (props = {}) =>
  mount(RelationSelect, {
    props: { kind: 'contact', creatable: true, ...props },
    global: { stubs: { ComboBox: ComboBoxStub } },
  });

const search = async (wrapper, text) => {
  wrapper.findComponent(ComboBoxStub).vm.$emit('search', text);
  await flushPromises();
};

const lastOption = wrapper =>
  wrapper.findComponent(ComboBoxStub).props('options').at(-1);

describe('RelationSelect', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    loadOptions.mockResolvedValue([]);
  });

  it('offers to create the typed contact when nothing matches', async () => {
    const wrapper = mountSelect();
    await search(wrapper, 'Mariana Albuquerque');

    expect(lastOption(wrapper)).toEqual({
      value: '__create__',
      label: 'Create “Mariana Albuquerque”',
    });
  });

  it('does not offer to create a contact that already exists', async () => {
    loadOptions.mockResolvedValue([
      { value: 4, label: 'Mariana Albuquerque (mariana@example.com)' },
    ]);
    const wrapper = mountSelect();
    await search(wrapper, 'mariana albuquerque');

    expect(lastOption(wrapper).value).toBe(4);
  });

  it('creates the record and selects it', async () => {
    createOption.mockResolvedValue({ value: 12, label: 'Mariana Albuquerque' });
    const wrapper = mountSelect();
    await search(wrapper, 'Mariana Albuquerque');

    wrapper
      .findComponent(ComboBoxStub)
      .vm.$emit('update:modelValue', '__create__');
    await flushPromises();

    expect(createOption).toHaveBeenCalledWith('contact', 'Mariana Albuquerque');
    expect(wrapper.emitted('pending')).toEqual([[true], [false]]);
    expect(wrapper.emitted('update:modelValue').at(-1)).toEqual([12]);
    expect(wrapper.emitted('update:label').at(-1)).toEqual([
      'Mariana Albuquerque',
    ]);
  });

  it('keeps the field empty and explains when creating fails', async () => {
    createOption.mockRejectedValue(new Error('422'));
    const wrapper = mountSelect();
    await search(wrapper, 'Mariana');

    wrapper
      .findComponent(ComboBoxStub)
      .vm.$emit('update:modelValue', '__create__');
    await flushPromises();

    expect(useAlert).toHaveBeenCalled();
    expect(wrapper.emitted('update:modelValue')).toBeUndefined();
  });

  it('never offers creation for the owner picker', async () => {
    const wrapper = mountSelect({ kind: 'assignee' });
    await search(wrapper, 'Paula');

    expect(lastOption(wrapper)).toBeUndefined();
  });
});
