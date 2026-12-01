import { flushPromises, mount } from '@vue/test-utils';
import { setActivePinia, createPinia } from 'pinia';
import { createRouter, createMemoryHistory } from 'vue-router';
import { createStore } from 'vuex';
import { withFullI18n } from 'test-i18n';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import CrmPipelinesAPI from 'dashboard/api/crm/pipelines';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import MetricCard from '../../components/MetricCard.vue';
import OverviewPage from '../OverviewPage.vue';

withFullI18n();

vi.mock('dashboard/composables/useAccount', () => ({
  useAccount: () => ({
    accountId: { value: 1 },
    accountScopedRoute: vi.fn(name => ({ name })),
  }),
}));

vi.mock('dashboard/api/crm/deals', () => ({
  default: { metrics: vi.fn() },
}));

vi.mock('dashboard/api/crm/pipelines', () => ({
  default: { get: vi.fn() },
}));

// The shared EmptyStateLayout renders a Policy wrapper, which reads a handful of
// Vuex getters even when it has nothing to show.
const createTestStore = () =>
  createStore({
    getters: {
      getCurrentUser: () => ({}),
      'accounts/isFeatureEnabledonAccount': () => () => true,
      'globalConfig/isOnChatwootCloud': () => false,
      'globalConfig/isACustomBrandedInstance': () => false,
    },
  });

const pipelinesPayload = [
  { id: 1, name: 'Sales', is_default: true, pipeline_stages: [] },
  { id: 2, name: 'Support', is_default: false, pipeline_stages: [] },
];

const metricsPayload = {
  summary: {
    total: 4,
    open_count: 2,
    won_count: 1,
    lost_count: 1,
    win_rate: 50,
  },
  currency_breakdown: [
    {
      currency: 'BRL',
      open_value: 100,
      won_value: 200,
      lost_value: 0,
      weighted_value: 50,
      average_value: 75,
    },
    {
      currency: 'USD',
      open_value: 40,
      won_value: 0,
      lost_value: 10,
      weighted_value: 20,
      average_value: 25,
    },
  ],
  stage_breakdown: [
    {
      stage: { id: 10, name: 'Qualify', color: '#123456', stage_type: 'open' },
      count: 2,
      values: [{ currency: 'BRL', value: 100 }],
    },
  ],
  assignee_breakdown: [
    { id: 7, name: 'Ada', count: 3, values: [{ currency: 'BRL', value: 100 }] },
    { id: null, name: null, count: 1, values: [] },
  ],
};

const emptyMetricsPayload = {
  summary: {
    total: 0,
    open_count: 0,
    won_count: 0,
    lost_count: 0,
    win_rate: 0,
  },
  currency_breakdown: [],
  stage_breakdown: [],
  assignee_breakdown: [],
};

const router = createRouter({
  history: createMemoryHistory(),
  routes: [{ path: '/:pathMatch(.*)*', component: { template: '<div />' } }],
});

const mountOverview = async () => {
  const wrapper = mount(OverviewPage, {
    global: { plugins: [createPinia(), router, createTestStore()] },
  });
  await flushPromises();
  return wrapper;
};

const dateInputs = wrapper => wrapper.findAll('input[type="date"]');

describe('OverviewPage', () => {
  beforeEach(() => {
    setActivePinia(createPinia());
    CrmPipelinesAPI.get.mockResolvedValue({
      data: { payload: pipelinesPayload },
    });
    CrmDealsAPI.metrics.mockResolvedValue({
      data: { payload: metricsPayload },
    });
  });

  it('loads the backend metrics for the default pipeline on mount', async () => {
    await mountOverview();

    expect(CrmDealsAPI.metrics).toHaveBeenCalledWith({ pipeline_id: 1 });
  });

  it('shows a loading state while the metrics request is in flight', async () => {
    const pending = Promise.withResolvers();
    CrmDealsAPI.metrics.mockReturnValue(pending.promise);

    const wrapper = mount(OverviewPage, {
      global: { plugins: [createPinia(), router, createTestStore()] },
    });
    await flushPromises();

    expect(wrapper.findComponent(Spinner).exists()).toBe(true);

    pending.resolve({ data: { payload: metricsPayload } });
    await flushPromises();

    expect(wrapper.findComponent(Spinner).exists()).toBe(false);
  });

  it('renders consolidated counts and keeps each currency separate', async () => {
    const wrapper = await mountOverview();

    expect(wrapper.text()).toContain('Deals');
    // Each currency is presented under its own heading; they are never summed.
    expect(wrapper.text()).toContain('BRL');
    expect(wrapper.text()).toContain('USD');
    // 5 consolidated cards + 5 monetary cards per currency bucket.
    expect(wrapper.findAllComponents(MetricCard)).toHaveLength(5 + 5 * 2);
  });

  it('requests fresh metrics when the pipeline changes', async () => {
    const wrapper = await mountOverview();
    CrmDealsAPI.metrics.mockClear();

    await wrapper.find('select').setValue(2);
    await flushPromises();

    expect(CrmDealsAPI.metrics).toHaveBeenCalledWith({ pipeline_id: 2 });
  });

  it('requests fresh metrics with the period when the dates change', async () => {
    const wrapper = await mountOverview();
    CrmDealsAPI.metrics.mockClear();

    const [fromInput, toInput] = dateInputs(wrapper);
    await fromInput.setValue('2026-01-01');
    await flushPromises();
    expect(CrmDealsAPI.metrics).toHaveBeenLastCalledWith({
      pipeline_id: 1,
      from: '2026-01-01',
    });

    await toInput.setValue('2026-01-31');
    await flushPromises();
    expect(CrmDealsAPI.metrics).toHaveBeenLastCalledWith({
      pipeline_id: 1,
      from: '2026-01-01',
      to: '2026-01-31',
    });
  });

  it('shows the empty state when the account has no deals', async () => {
    CrmDealsAPI.metrics.mockResolvedValue({
      data: { payload: emptyMetricsPayload },
    });

    const wrapper = await mountOverview();

    expect(wrapper.text()).toContain('No deals yet');
  });

  it('shows an error state and drops the previous metrics when a request fails', async () => {
    const wrapper = await mountOverview();
    expect(wrapper.text()).toContain('BRL');

    CrmDealsAPI.metrics.mockRejectedValueOnce({
      response: { data: { message: 'Boom' } },
    });
    await wrapper.find('select').setValue(2);
    await flushPromises();

    expect(wrapper.text()).toContain('Boom');
    // The previous figures must not be shown as if they were the new result.
    expect(wrapper.text()).not.toContain('BRL');
  });
});
