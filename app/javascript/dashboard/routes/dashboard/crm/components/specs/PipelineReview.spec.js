import { flushPromises, mount } from '@vue/test-utils';
import { createPinia } from 'pinia';
import { createMemoryHistory, createRouter, RouterView } from 'vue-router';
import { withFullI18n } from 'test-i18n';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { useCrmDealLossReasonsStore } from 'dashboard/stores/crm/dealLossReasons';
import CrmReportsAPI from 'dashboard/api/crm/reports';
import PipelinePage from '../../pages/PipelinePage.vue';
import ReportsPage from '../../pages/ReportsPage.vue';
import DealDetailPage from '../../pages/DealDetailPage.vue';
import KanbanBoard from '../KanbanBoard.vue';
import DealCard from '../DealCard.vue';

withFullI18n();

vi.mock('dashboard/composables/store', () => ({
  useMapGetter: name => {
    if (name === 'accounts/isFeatureEnabledonAccount') {
      return { value: () => false };
    }
    if (name === 'attributes/getDealAttributes') return { value: [] };
    return { value: { id: 9 } };
  },
}));
vi.mock('dashboard/composables/useAdmin', () => ({
  useAdmin: () => ({ isAdmin: false }),
}));
vi.mock('dashboard/composables/useAccount', () => ({
  useAccount: () => ({
    accountId: { value: 1 },
    accountScopedRoute: (name, params, query) => ({
      name,
      params: { accountId: '1', ...params },
      query,
    }),
  }),
}));
vi.mock('dashboard/composables/usePolicy', () => ({
  usePolicy: () => ({ checkPermissions: () => false }),
}));
vi.mock('dashboard/api/crm/reports', () => ({
  default: { get: vi.fn() },
}));

const makeDeal = (id, attributes = {}) => ({
  id,
  name: `Deal ${id}`,
  status: 'open',
  pipelineId: 4,
  pipelineStageId: 11,
  assigneeId: 9,
  boardInsights: { openTasksCount: 0 },
  ...attributes,
});

describe('PipelinePage review', () => {
  it('opens the stage from the sales report and combines review, owner and search filters', async () => {
    const pinia = createPinia();
    const deals = useCrmDealsStore(pinia);
    const pipelines = useCrmPipelinesStore(pinia);
    const lossReasons = useCrmDealLossReasonsStore(pinia);
    pipelines.records = [
      {
        id: 4,
        name: 'Services',
        pipelineStages: [
          { id: 11, name: 'Proposal', stageType: 'open' },
          { id: 12, name: 'Negotiation', stageType: 'open' },
        ],
      },
    ];
    deals.records = [
      makeDeal(1),
      makeDeal(2, { boardInsights: { openTasksCount: 1 } }),
      makeDeal(3, { pipelineStageId: 12 }),
      makeDeal(4, { status: 'lost' }),
      makeDeal(5, { pipelineId: 7 }),
      makeDeal(6, { assigneeId: 12 }),
      makeDeal(7),
    ];
    vi.spyOn(deals, 'fetchAll').mockResolvedValue(deals.records);
    vi.spyOn(deals, 'show').mockResolvedValue(deals.records[6]);
    vi.spyOn(lossReasons, 'ensureLoaded').mockResolvedValue([]);
    CrmReportsAPI.get.mockResolvedValue({
      data: {
        payload: {
          pipeline: { id: 4 },
          funnel: [
            {
              stage_id: 11,
              name: 'Proposal',
              entered: 4,
              conversion_rate: 25,
              average_hours: 18,
            },
          ],
          agents: [],
        },
      },
    });
    const router = createRouter({
      history: createMemoryHistory(),
      routes: [
        {
          path: '/app/accounts/:accountId/crm/pipeline',
          name: 'crm_pipeline_index',
          component: PipelinePage,
        },
        {
          path: '/app/accounts/:accountId/crm/reports',
          component: ReportsPage,
        },
        {
          path: '/app/accounts/:accountId/crm/deals/:dealId',
          name: 'crm_deal_detail_index',
          component: DealDetailPage,
        },
      ],
    });
    await router.push('/app/accounts/1/crm/reports');

    const wrapper = mount(RouterView, {
      global: {
        plugins: [pinia, router],
        stubs: {
          Draggable: {
            props: ['modelValue'],
            template:
              '<div><slot v-for="deal in modelValue" name="item" :element="deal" /></div>',
          },
          DealFormDialog: true,
          LoseDealDialog: true,
          ConversationsTab: true,
          DealHeaderActions: true,
          DealNextStep: true,
          Teleport: true,
          ModulePageLayout: {
            template: '<div><slot name="actions" /><slot /></div>',
          },
        },
      },
    });
    await flushPromises();
    await wrapper
      .get('a[aria-label="Review open deals in Proposal"]')
      .trigger('click');
    await flushPromises();
    const board = wrapper.getComponent(KanbanBoard);
    const visibleIds = () => board.props('deals').map(deal => deal.id);
    expect(visibleIds()).toEqual([1, 2, 6, 7]);
    expect(board.props('isFiltered')).toBe(true);

    await wrapper
      .get('select[aria-label="Filter deals by follow-up"]')
      .setValue('no_next_step');
    await flushPromises();
    expect(visibleIds()).toEqual([1, 6, 7]);
    expect(router.currentRoute.value.query.stageId).toBe('11');

    await wrapper.get('button[aria-pressed="false"]').trigger('click');
    await wrapper.get('input[role="searchbox"]').setValue('Deal 7');
    expect(visibleIds()).toEqual([7]);
    expect(deals.fetchAll).toHaveBeenCalledTimes(1);
    deals.meta = { totalCount: 501, page: 1 };
    await flushPromises();
    expect(wrapper.get('[role="status"]').text()).toContain('first 500 deals');

    await board.getComponent(DealCard).trigger('click');
    await flushPromises();
    expect(router.currentRoute.value.name).toBe('crm_pipeline_index');
    expect(wrapper.get('[role="dialog"]').attributes('aria-label')).toBe(
      'Deal 7'
    );
    await wrapper.get('[role="dialog"] a').trigger('click');
    await flushPromises();
    await wrapper
      .findAll('button')
      .find(button => button.text() === 'Back to board review')
      .trigger('click');
    await flushPromises();
    expect(router.currentRoute.value.query).toMatchObject({
      pipelineId: '4',
      review: 'no_next_step',
      stageId: '11',
    });
    wrapper.unmount();
  });
});
