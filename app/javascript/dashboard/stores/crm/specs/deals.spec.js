import { setActivePinia, createPinia } from 'pinia';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import { useCrmDealsStore } from '../deals';
import {
  CRM_DEALS_PER_PAGE,
  CRM_DEALS_MAX_PAGES,
} from 'dashboard/helper/crm/constants';

vi.mock('dashboard/api/crm/deals', () => ({
  default: {
    get: vi.fn(),
    summary: vi.fn(),
    reorder: vi.fn(),
    show: vi.fn(),
    create: vi.fn(),
    update: vi.fn(),
    delete: vi.fn(),
    move: vi.fn(),
    close: vi.fn(),
    reopen: vi.fn(),
  },
}));

vi.mock('dashboard/store/utils/api', () => ({
  throwErrorMessage: vi.fn(error => {
    throw new Error(
      error?.response?.data?.message || error?.message || 'error'
    );
  }),
}));

describe('crm deals store', () => {
  let store;

  beforeEach(() => {
    setActivePinia(createPinia());
    store = useCrmDealsStore();
    vi.clearAllMocks();
  });

  describe('get', () => {
    it('sends the filters, camelizes records and stores meta', async () => {
      CrmDealsAPI.get.mockResolvedValue({
        data: {
          payload: [
            {
              id: 1,
              name: 'Deal A',
              pipeline_stage_id: 2,
              value: '10.0',
              custom_attributes: { my_key: 'keep' },
            },
          ],
          meta: { count: 1, current_page: 1 },
        },
      });

      await store.get({ pipelineId: 5, status: 'open' });

      expect(CrmDealsAPI.get).toHaveBeenCalledWith(
        {
          page: 1,
          pipeline_id: 5,
          status: 'open',
        },
        { signal: undefined }
      );
      expect(store.getDealById(1)).toMatchObject({
        id: 1,
        name: 'Deal A',
        pipelineStageId: 2,
        customAttributes: { my_key: 'keep' },
      });
      expect(store.getMeta).toEqual({ totalCount: 1, page: 1 });
      expect(store.getUIFlags.fetchingList).toBe(false);
    });

    it('forwards the search term and period as server side filters', async () => {
      CrmDealsAPI.get.mockResolvedValue({
        data: { payload: [], meta: { count: 0, current_page: 1 } },
      });

      await store.get({
        search: 'acme',
        from: '2024-01-01',
        to: '2024-01-31',
        sort: 'newest',
        page: 3,
      });

      expect(CrmDealsAPI.get).toHaveBeenCalledWith(
        {
          page: 3,
          q: 'acme',
          from: '2024-01-01',
          to: '2024-01-31',
          sort: 'newest',
        },
        { signal: undefined }
      );
    });

    it('surfaces the API error and clears the loading flag', async () => {
      CrmDealsAPI.get.mockRejectedValue({
        response: { data: { message: 'Nope' } },
      });

      await expect(store.get()).rejects.toThrow('Nope');
      expect(store.getUIFlags.fetchingList).toBe(false);
    });

    it('sends a distinct filter for deals without an assignee', async () => {
      CrmDealsAPI.get.mockResolvedValue({
        data: { payload: [], meta: { count: 0, current_page: 1 } },
      });

      await store.get({ assigneeId: 'unassigned' });

      expect(CrmDealsAPI.get).toHaveBeenCalledWith(
        { page: 1, assignment: 'unassigned' },
        { signal: undefined }
      );
    });

    it('does not toggle the loading flag on a silent refresh', async () => {
      CrmDealsAPI.get.mockResolvedValue({
        data: { payload: [], meta: { count: 0, current_page: 1 } },
      });
      store.setUIFlag({ fetchingList: true });

      await store.get({}, { silent: true });

      expect(store.getUIFlags.fetchingList).toBe(true);
    });
  });

  describe('fetchAll', () => {
    it('walks pages until a short page and stores every deal', async () => {
      const fullPage = Array.from({ length: CRM_DEALS_PER_PAGE }, (_, i) => ({
        id: i + 1,
        name: `Deal ${i + 1}`,
      }));

      CrmDealsAPI.get
        .mockResolvedValueOnce({
          data: { payload: fullPage, meta: { count: 26, current_page: 1 } },
        })
        .mockResolvedValueOnce({
          data: {
            payload: [{ id: 26, name: 'Deal 26' }],
            meta: { count: 26, current_page: 2 },
          },
        });

      const all = await store.fetchAll({ pipelineId: 2 });

      expect(all).toHaveLength(26);
      expect(store.getDeals).toHaveLength(26);
      expect(store.getMeta).toEqual({ totalCount: 26, page: 1 });
      expect(CrmDealsAPI.get).toHaveBeenCalledTimes(2);
      expect(CrmDealsAPI.get).toHaveBeenNthCalledWith(2, {
        page: 2,
        pipeline_id: 2,
      });
      expect(store.getUIFlags.fetchingList).toBe(false);
    });

    it('stops at the page cap so an oversized pipeline cannot hang the board', async () => {
      const fullPage = Array.from({ length: CRM_DEALS_PER_PAGE }, (_, i) => ({
        id: i + 1,
        name: `Deal ${i + 1}`,
      }));

      CrmDealsAPI.get.mockResolvedValue({
        data: { payload: fullPage, meta: { count: 1000, current_page: 1 } },
      });

      const all = await store.fetchAll();

      expect(all).toHaveLength(CRM_DEALS_PER_PAGE * CRM_DEALS_MAX_PAGES);
      expect(store.getMeta.totalCount).toBe(1000);
      expect(CrmDealsAPI.get).toHaveBeenCalledTimes(CRM_DEALS_MAX_PAGES);
      expect(store.getUIFlags.fetchingList).toBe(false);
    });
  });

  describe('fetchSummary', () => {
    it('sends the viewer time zone along with a period', async () => {
      CrmDealsAPI.summary.mockResolvedValue({ data: { payload: {} } });

      await store.fetchSummary({ from: '2026-12-01', to: '2026-12-12' });

      expect(CrmDealsAPI.summary).toHaveBeenCalledWith({
        from: '2026-12-01',
        to: '2026-12-12',
        timezone: Intl.DateTimeFormat().resolvedOptions().timeZone,
      });
    });

    it('stores the camelized summary payload from the metrics endpoint', async () => {
      CrmDealsAPI.summary.mockResolvedValue({
        data: {
          payload: {
            currency: 'USD',
            total_count: 3,
            open_value: 100.0,
            stage_breakdown: [{ pipeline_stage_id: 2, count: 3, value: 350.0 }],
          },
        },
      });

      const summary = await store.fetchSummary({
        pipelineId: 1,
        currency: 'USD',
      });

      expect(CrmDealsAPI.summary).toHaveBeenCalledWith({
        pipeline_id: 1,
        currency: 'USD',
      });
      expect(summary.totalCount).toBe(3);
      expect(store.getSummary.stageBreakdown[0]).toEqual({
        pipelineStageId: 2,
        count: 3,
        value: 350,
      });
      expect(store.getUIFlags.fetchingSummary).toBe(false);
    });
  });

  describe('reorder', () => {
    it('posts the stage and order then re-sorts the local records', async () => {
      CrmDealsAPI.get.mockResolvedValue({
        data: {
          payload: [
            { id: 1, name: 'A', position: 0 },
            { id: 2, name: 'B', position: 1 },
            { id: 3, name: 'C', position: 2 },
          ],
          meta: { count: 3, current_page: 1 },
        },
      });
      CrmDealsAPI.reorder.mockResolvedValue({ data: {} });
      await store.get();

      await store.reorder({ pipelineStageId: 7, dealIds: [3, 1, 2] });

      expect(CrmDealsAPI.reorder).toHaveBeenCalledWith({
        pipeline_stage_id: 7,
        deal_ids: [3, 1, 2],
      });
      expect(store.getDeals.map(deal => deal.id)).toEqual([3, 1, 2]);
      expect(store.getUIFlags.reorderingItem).toBe(false);
    });
  });

  describe('show', () => {
    it('upserts the deal and marks it active', async () => {
      CrmDealsAPI.show.mockResolvedValue({
        data: { payload: { id: 3, name: 'Detail', status: 'open' } },
      });

      const deal = await store.show(3);

      expect(CrmDealsAPI.show).toHaveBeenCalledWith(3);
      expect(deal).toMatchObject({ id: 3 });
      expect(store.getActiveDeal).toMatchObject({ id: 3 });
      expect(store.getUIFlags.fetchingItem).toBe(false);
    });
  });

  describe('create', () => {
    it('posts the create payload and upserts the response', async () => {
      CrmDealsAPI.create.mockResolvedValue({
        data: { payload: { id: 9, name: 'New' } },
      });

      const deal = await store.create({
        name: 'New',
        value: 100,
        pipelineId: 1,
        pipelineStageId: 2,
        contactId: null,
        companyId: 3,
      });

      expect(CrmDealsAPI.create).toHaveBeenCalledWith({
        deal: {
          name: 'New',
          value: '100.00',
          currency: null,
          probability: null,
          expected_close_date: null,
          source: null,
          pipeline_id: 1,
          pipeline_stage_id: 2,
          contact_id: null,
          company_id: 3,
        },
      });
      expect(deal).toMatchObject({ id: 9 });
      expect(store.getDealById(9)).toMatchObject({ id: 9 });
      expect(store.getUIFlags.creatingItem).toBe(false);
    });
  });

  describe('update', () => {
    it('posts only editable fields and upserts the response', async () => {
      CrmDealsAPI.update.mockResolvedValue({
        data: { payload: { id: 9, name: 'Edited' } },
      });

      await store.update({ id: 9, name: 'Edited', value: 50 });

      expect(CrmDealsAPI.update).toHaveBeenCalledWith(9, {
        deal: {
          name: 'Edited',
          value: '50.00',
          currency: null,
          probability: null,
          expected_close_date: null,
          source: null,
        },
      });
      expect(store.getDealById(9).name).toBe('Edited');
      expect(store.getUIFlags.updatingItem).toBe(false);
    });
  });

  describe('delete', () => {
    it('removes the deal and clears the active id', async () => {
      CrmDealsAPI.show.mockResolvedValue({
        data: { payload: { id: 3, name: 'Detail' } },
      });
      CrmDealsAPI.delete.mockResolvedValue({ data: {} });
      await store.show(3);

      await store.delete(3);

      expect(CrmDealsAPI.delete).toHaveBeenCalledWith(3);
      expect(store.getDealById(3)).toBeNull();
      expect(store.getActiveDeal).toBeNull();
      expect(store.getUIFlags.deletingItem).toBe(false);
    });
  });

  describe('move/close/reopen', () => {
    it('sends move params built from the payload', async () => {
      CrmDealsAPI.move.mockResolvedValue({
        data: { payload: { id: 1, status: 'lost' } },
      });

      await store.move(1, { pipelineStageId: 7, lostReasonId: 3 });

      expect(CrmDealsAPI.move).toHaveBeenCalledWith(1, {
        pipeline_stage_id: 7,
        lost_reason_id: 3,
      });
      expect(store.getUIFlags.movingItem).toBe(false);
    });

    it('sends close params', async () => {
      CrmDealsAPI.close.mockResolvedValue({
        data: { payload: { id: 1, status: 'won' } },
      });

      await store.close(1, { status: 'won' });

      expect(CrmDealsAPI.close).toHaveBeenCalledWith(1, { status: 'won' });
      expect(store.getUIFlags.closingItem).toBe(false);
    });

    it('sends reopen params', async () => {
      CrmDealsAPI.reopen.mockResolvedValue({
        data: { payload: { id: 1, status: 'open' } },
      });

      await store.reopen(1, { pipelineStageId: 4 });

      expect(CrmDealsAPI.reopen).toHaveBeenCalledWith(1, {
        pipeline_stage_id: 4,
      });
      expect(store.getUIFlags.reopeningItem).toBe(false);
    });
  });
});
