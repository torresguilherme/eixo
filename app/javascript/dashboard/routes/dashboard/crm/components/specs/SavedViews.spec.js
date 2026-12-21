import { flushPromises, mount } from '@vue/test-utils';
import { ref } from 'vue';
import CustomViewsAPI from 'dashboard/api/customViews';
import SavedViewDialog from 'dashboard/components-next/filter/SavedViewDialog.vue';
import SavedViews from 'dashboard/components-next/table/SavedViews.vue';

const uiSettings = ref({});
const openSavedView = vi.fn();

vi.mock('dashboard/composables/useUISettings', () => ({
  useUISettings: () => ({ uiSettings }),
}));
vi.mock('dashboard/composables/store', async () => {
  const { ref: vueRef } = await import('vue');
  return { useMapGetter: () => vueRef({ id: 42 }) };
});
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
vi.mock('dashboard/api/customViews', () => ({
  default: {
    getCustomViewsByFilterType: vi.fn(),
    create: vi.fn(),
    update: vi.fn(),
    deleteCustomViews: vi.fn(),
  },
}));
vi.mock('vue-i18n', () => ({
  useI18n: () => ({
    t: (key, params) => (params ? `${key}:${Object.values(params)}` : key),
  }),
}));

const empty = { search: '', status: '', assigneeId: '', sort: '' };
const saved = {
  id: 7,
  name: 'Oldest open',
  query: { status: 'open', sort: 'oldest' },
  lock_version: 0,
  editable: true,
  shared: true,
};

const mountViews = async (filters = empty) => {
  const wrapper = mount(SavedViews, {
    props: { filters, keys: Object.keys(empty) },
    global: {
      stubs: {
        Button: {
          props: ['label'],
          emits: ['click'],
          template: '<button @click="$emit(\'click\')">{{ label }}</button>',
        },
        Dialog: {
          methods: { open: vi.fn(), close: vi.fn() },
          template: '<div />',
        },
        SavedViewDialog: {
          methods: { open: openSavedView, close: vi.fn() },
          template: '<div />',
        },
      },
    },
  });
  await flushPromises();
  return wrapper;
};

describe('SavedViews', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    uiSettings.value = {};
    CustomViewsAPI.getCustomViewsByFilterType.mockResolvedValue({ data: [] });
  });

  it('applies the unassigned view and clears previous filters', async () => {
    const wrapper = await mountViews({
      ...empty,
      status: 'open',
      assigneeId: 42,
    });
    const button = wrapper
      .findAll('button')
      .find(item => item.text() === 'CRM.COMMON.UNASSIGNED');
    await button.trigger('click');

    expect(wrapper.emitted('apply')[0][0]).toEqual({
      ...empty,
      assigneeId: 'unassigned',
    });
    wrapper.unmount();
  });

  it('creates a shared view with the current filters and ordering via the account API', async () => {
    const filters = { ...empty, search: 'Clinics', sort: 'oldest' };
    CustomViewsAPI.create.mockResolvedValue({
      data: { ...saved, query: filters },
    });
    const wrapper = await mountViews(filters);
    await wrapper
      .findAll('button')
      .find(item => item.text() === 'CRM.VIEWS.SAVE_CURRENT')
      .trigger('click');
    wrapper.getComponent(SavedViewDialog).vm.$emit('save', {
      name: saved.name,
      shared: true,
    });
    await flushPromises();

    expect(CustomViewsAPI.create).toHaveBeenCalledWith({
      custom_filter: {
        filter_type: 'deal',
        name: saved.name,
        shared: true,
        query: filters,
      },
    });
    expect(wrapper.emitted('apply')[0][0]).toEqual(filters);
    wrapper.unmount();
  });

  it('lets a colleague apply and copy a shared view without update or remove controls', async () => {
    CustomViewsAPI.getCustomViewsByFilterType.mockResolvedValue({
      data: [{ ...saved, editable: false }],
    });
    const wrapper = await mountViews();
    await wrapper.get('select').setValue(saved.id);

    expect(wrapper.emitted('apply')[0][0]).toEqual({
      ...empty,
      ...saved.query,
    });
    expect(wrapper.find('[aria-label="CRM.VIEWS.DUPLICATE"]').exists()).toBe(
      true
    );
    expect(wrapper.find('[aria-label="CRM.VIEWS.EDIT"]').exists()).toBe(false);
    expect(wrapper.find('[aria-label^="CRM.VIEWS.REMOVE"]').exists()).toBe(
      false
    );
    wrapper.unmount();
  });

  it('keeps views without an account in recovery, without applying or saving them automatically', async () => {
    uiSettings.value = {
      crm_deals_saved_views: [
        { id: 'own-1', name: 'Legacy', filters: { sort: 'newest' } },
      ],
    };
    const wrapper = await mountViews();
    await wrapper.get('select').setValue('own-1');

    expect(wrapper.emitted('apply')).toBeUndefined();
    expect(CustomViewsAPI.create).not.toHaveBeenCalled();
    expect(openSavedView).toHaveBeenCalledWith(
      expect.objectContaining({ legacy: true, name: 'Legacy', shared: false })
    );
    wrapper.unmount();
  });
});
