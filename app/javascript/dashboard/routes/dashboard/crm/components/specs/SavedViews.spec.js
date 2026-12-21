import { mount } from '@vue/test-utils';
import { ref } from 'vue';
import SavedViews from '../SavedViews.vue';

const uiSettings = ref({});
const updateUISettings = vi.fn(settings => {
  uiSettings.value = { ...uiSettings.value, ...settings };
});

vi.mock('dashboard/composables/useUISettings', () => ({
  useUISettings: () => ({ uiSettings, updateUISettings }),
}));
vi.mock('dashboard/composables/store', async () => {
  const { ref: vueRef } = await import('vue');
  return { useMapGetter: () => vueRef({ id: 42 }) };
});
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
vi.mock('vue-i18n', () => ({
  useI18n: () => ({
    t: (key, params) => (params ? `${key}:${Object.values(params)}` : key),
  }),
}));

const KEYS = ['search', 'status', 'assigneeId', 'sort'];
const empty = { search: '', status: '', assigneeId: '', sort: '' };

const mountViews = filters =>
  mount(SavedViews, {
    props: { filters, keys: KEYS, storageKey: 'views' },
    global: {
      stubs: {
        Button: {
          props: ['label'],
          emits: ['click'],
          template:
            '<button class="btn" :type="$attrs.type" @click="$emit(\'click\')">{{ label }}</button>',
        },
      },
    },
  });

describe('SavedViews', () => {
  beforeEach(() => {
    uiSettings.value = {};
    updateUISettings.mockClear();
  });

  it('applies the "my open" view with the current user', async () => {
    const wrapper = mountViews(empty);
    await wrapper.find('button').trigger('click');
    expect(wrapper.emitted('apply')[0][0]).toEqual({
      search: '',
      status: 'open',
      assigneeId: 42,
      sort: '',
    });
  });

  it('offers to save only when filters differ from every view', () => {
    expect(mountViews(empty).text()).not.toContain('CRM.VIEWS.SAVE_CURRENT');
    expect(mountViews({ ...empty, status: 'open' }).text()).not.toContain(
      'CRM.VIEWS.SAVE_CURRENT'
    );
    expect(mountViews({ ...empty, search: 'clínica' }).text()).toContain(
      'CRM.VIEWS.SAVE_CURRENT'
    );
  });

  it('applies the unassigned view without retaining other filters', async () => {
    const wrapper = mountViews({ ...empty, status: 'open', assigneeId: 42 });
    const unassigned = wrapper
      .findAll('button')
      .find(button => button.text() === 'CRM.COMMON.UNASSIGNED');

    await unassigned.trigger('click');

    expect(wrapper.emitted('apply')).toEqual([
      [{ ...empty, assigneeId: 'unassigned' }],
    ]);
  });

  it('saves the current filters under a name and removes it', async () => {
    const wrapper = mountViews({ ...empty, search: 'clínica', sort: 'newest' });
    await wrapper.find('button.btn').trigger('click');
    await wrapper.find('form input').setValue('Clínicas');
    await wrapper.find('form').trigger('submit');

    const [saved] = updateUISettings.mock.calls[0][0].views;
    expect(saved).toMatchObject({
      name: 'Clínicas',
      filters: { ...empty, search: 'clínica', sort: 'newest' },
    });

    await wrapper.vm.$nextTick();
    await wrapper
      .findAll('button')
      .find(button => button.text() === 'Clínicas')
      .trigger('click');
    expect(wrapper.emitted('apply')).toEqual([[saved.filters]]);
    await wrapper
      .find('[aria-label="CRM.VIEWS.REMOVE:Clínicas"]')
      .trigger('click');
    expect(uiSettings.value.views).toEqual([]);
  });
});
