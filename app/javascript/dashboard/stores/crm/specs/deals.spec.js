import { setActivePinia, createPinia } from 'pinia';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import CrmPipelineBoardAPI from 'dashboard/api/crm/pipelineBoard';
import { useCrmDealsStore } from '../deals';

vi.mock('dashboard/api/crm/deals', () => ({
  default: {
    get: vi.fn(),
    metrics: vi.fn(),
    show: vi.fn(),
    create: vi.fn(),
    update: vi.fn(),
    delete: vi.fn(),
    move: vi.fn(),
    close: vi.fn(),
    reopen: vi.fn(),
    suggest: vi.fn(),
  },
}));

vi.mock('dashboard/api/crm/pipelineBoard', () => ({
  default: {
    get: vi.fn(),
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

      expect(CrmDealsAPI.get).toHaveBeenCalledWith({
        page: 1,
        pipeline_id: 5,
        status: 'open',
      });
      expect(store.getDealById(1)).toMatchObject({
        id: 1,
        name: 'Deal A',
        pipelineStageId: 2,
        customAttributes: { my_key: 'keep' },
      });
      expect(store.getMeta).toEqual({ totalCount: 1, page: 1 });
      expect(store.getUIFlags.fetchingList).toBe(false);
    });

    it('surfaces the API error and clears the loading flag', async () => {
      CrmDealsAPI.get.mockRejectedValue({
        response: { data: { message: 'Nope' } },
      });

      await expect(store.get()).rejects.toThrow('Nope');
      expect(store.getUIFlags.fetchingList).toBe(false);
    });
  });

  describe('fetchMetrics', () => {
    it('requests the aggregated metrics with the filters and camelizes them', async () => {
      CrmDealsAPI.metrics.mockResolvedValue({
        data: {
          payload: {
            summary: {
              total: 3,
              open_count: 2,
              won_count: 1,
              lost_count: 0,
              win_rate: 100,
            },
            currency_breakdown: [
              {
                currency: 'BRL',
                open_value: '10.0',
                weighted_value: '5.0',
                average_value: '3.33',
              },
            ],
            stage_breakdown: [
              {
                stage: { id: 1, name: 'Qualify', stage_type: 'open' },
                count: 2,
                values: [{ currency: 'BRL', value: '10.0' }],
              },
            ],
            assignee_breakdown: [],
          },
        },
      });

      const metrics = await store.fetchMetrics({
        pipelineId: 5,
        from: '2026-01-01',
        to: '2026-01-31',
      });

      expect(CrmDealsAPI.metrics).toHaveBeenCalledWith({
        pipeline_id: 5,
        from: '2026-01-01',
        to: '2026-01-31',
      });
      expect(metrics.summary.openCount).toBe(2);
      expect(metrics.currencyBreakdown[0].openValue).toBe('10.0');
      expect(metrics.stageBreakdown[0].stage.stageType).toBe('open');
      expect(store.getMetrics).toBe(metrics);
      expect(store.getUIFlags.fetchingMetrics).toBe(false);
    });

    it('omits empty filters from the request', async () => {
      CrmDealsAPI.metrics.mockResolvedValue({
        data: { payload: { summary: {} } },
      });

      await store.fetchMetrics({ pipelineId: undefined, from: '', to: null });

      expect(CrmDealsAPI.metrics).toHaveBeenCalledWith({});
    });

    it('clears the previous metrics and records the error when the request fails', async () => {
      CrmDealsAPI.metrics.mockResolvedValueOnce({
        data: { payload: { summary: { total: 9 } } },
      });
      await store.fetchMetrics({ pipelineId: 5 });
      expect(store.getMetrics.summary.total).toBe(9);

      CrmDealsAPI.metrics.mockRejectedValueOnce({
        response: { data: { message: 'Nope' } },
      });

      await expect(store.fetchMetrics({ pipelineId: 6 })).rejects.toThrow(
        'Nope'
      );
      expect(store.getMetrics).toBeNull();
      expect(store.getMetricsError).toBe('Nope');
      expect(store.getUIFlags.fetchingMetrics).toBe(false);
    });

    it('does not expose the old paginated walk', () => {
      expect(store.fetchAllDeals).toBeUndefined();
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
          value: 100,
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
          value: 50,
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

  describe('board', () => {
    const boardStages = () => [
      {
        id: 1,
        name: 'Qualify',
        stage_type: 'open',
        meta: { count: 30, page: 1, has_more: true },
        deals: [{ id: 10, name: 'D1', pipeline_stage_id: 1, value: '10.0' }],
      },
      {
        id: 2,
        name: 'Proposal',
        stage_type: 'open',
        meta: { count: 1, page: 1, has_more: false },
        deals: [{ id: 20, name: 'D2', pipeline_stage_id: 2 }],
      },
    ];

    it('loads every column first page with per-column meta', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValue({
        data: { payload: { stages: boardStages() } },
      });

      await store.fetchBoard(5);

      expect(CrmPipelineBoardAPI.get).toHaveBeenCalledWith(5, {});
      expect(store.getDeals).toHaveLength(2);
      expect(store.getDealById(10)).toMatchObject({
        id: 10,
        pipelineStageId: 1,
        value: '10.0',
      });
      expect(store.getBoardStageMeta(1)).toMatchObject({
        count: 30,
        page: 1,
        hasMore: true,
        isLoading: false,
        error: null,
      });
      expect(store.getBoardStageMeta(2)).toMatchObject({
        count: 1,
        hasMore: false,
      });
      expect(store.getUIFlags.fetchingBoard).toBe(false);
    });

    it('surfaces the API error and clears the board loading flag', async () => {
      CrmPipelineBoardAPI.get.mockRejectedValue({
        response: { data: { message: 'Nope' } },
      });

      await expect(store.fetchBoard(5)).rejects.toThrow('Nope');
      expect(store.getUIFlags.fetchingBoard).toBe(false);
      expect(store.getDeals).toEqual([]);
    });

    it('appends the next page of one column without touching the others', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: { payload: { stages: boardStages() } },
      });
      await store.fetchBoard(5);

      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                meta: { count: 30, page: 2, has_more: true },
                deals: [
                  { id: 11, name: 'D3', pipeline_stage_id: 1 },
                  { id: 10, name: 'Duplicate', pipeline_stage_id: 1 },
                ],
              },
            ],
          },
        },
      });

      await store.loadMoreBoardStage(5, 1);

      expect(CrmPipelineBoardAPI.get).toHaveBeenNthCalledWith(2, 5, {
        pipeline_stage_id: 1,
        page: 2,
      });
      // The duplicate id 10 is not added twice.
      expect(store.getDeals.map(deal => deal.id)).toEqual([10, 20, 11]);
      expect(store.getBoardStageMeta(1)).toMatchObject({
        page: 2,
        hasMore: true,
      });
      // Column 2 was neither refetched nor reset.
      expect(CrmPipelineBoardAPI.get).toHaveBeenCalledTimes(2);
      expect(store.getBoardStageMeta(2)).toMatchObject({ count: 1 });
    });

    it('ignores load more when the column has no more pages', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValue({
        data: { payload: { stages: boardStages() } },
      });
      await store.fetchBoard(5);
      CrmPipelineBoardAPI.get.mockClear();

      await store.loadMoreBoardStage(5, 2);

      expect(CrmPipelineBoardAPI.get).not.toHaveBeenCalled();
    });

    it('ignores overlapping load more requests for the same column', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: { payload: { stages: boardStages() } },
      });
      await store.fetchBoard(5);

      let resolvePage;
      CrmPipelineBoardAPI.get.mockImplementationOnce(
        () =>
          new Promise(resolve => {
            resolvePage = resolve;
          })
      );

      const pending = store.loadMoreBoardStage(5, 1);
      expect(store.getBoardStageMeta(1).isLoading).toBe(true);

      await store.loadMoreBoardStage(5, 1);
      expect(CrmPipelineBoardAPI.get).toHaveBeenCalledTimes(2);

      resolvePage({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                meta: { count: 30, page: 2, has_more: true },
                deals: [],
              },
            ],
          },
        },
      });
      await pending;
      expect(store.getBoardStageMeta(1).isLoading).toBe(false);
    });

    it('keeps a column error for retry instead of throwing', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: { payload: { stages: boardStages() } },
      });
      await store.fetchBoard(5);

      CrmPipelineBoardAPI.get.mockRejectedValueOnce({
        response: { data: { message: 'Failed' } },
      });

      await store.loadMoreBoardStage(5, 1);

      expect(store.getBoardStageMeta(1)).toMatchObject({
        isLoading: false,
        error: 'Failed',
        hasMore: true,
      });
    });

    it('keeps column totals in step after a deal moves stage', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValue({
        data: { payload: { stages: boardStages() } },
      });
      await store.fetchBoard(5);

      CrmDealsAPI.move.mockResolvedValue({
        data: { payload: { id: 10, pipeline_stage_id: 2, status: 'open' } },
      });

      await store.move(10, { pipelineStageId: 2 });

      expect(store.getBoardStageMeta(1).count).toBe(29);
      expect(store.getBoardStageMeta(2).count).toBe(2);
    });

    // Deferred promise helper: lets a test start a request, switch context and
    // only then settle the in-flight promise, with no timers involved.
    const deferred = () => {
      let resolve;
      let reject;
      const promise = new Promise((res, rej) => {
        resolve = res;
        reject = rej;
      });
      return { promise, resolve, reject };
    };

    it('discards a load-more response from a pipeline the user switched away from', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: { payload: { stages: boardStages() } },
      });
      await store.fetchBoard(5);

      const pendingPage = deferred();
      CrmPipelineBoardAPI.get.mockImplementationOnce(() => pendingPage.promise);
      const pending = store.loadMoreBoardStage(5, 1);

      // The user switches to another pipeline while the load-more is in flight.
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: {
          payload: {
            stages: [
              {
                id: 99,
                name: 'Other',
                stage_type: 'open',
                meta: { count: 1, page: 1, has_more: false },
                deals: [{ id: 500, name: 'Other', pipeline_stage_id: 99 }],
              },
            ],
          },
        },
      });
      await store.fetchBoard(9);

      // The stale page finally resolves with deals from the old pipeline.
      pendingPage.resolve({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                meta: { count: 30, page: 2, has_more: true },
                deals: [{ id: 11, name: 'Old', pipeline_stage_id: 1 }],
              },
            ],
          },
        },
      });
      await pending;

      expect(store.getDeals.map(deal => deal.id)).toEqual([500]);
      expect(store.getBoardStageMeta(1)).toBeNull();
      expect(store.getBoardStageMeta(99)).toMatchObject({ count: 1 });
    });

    it('does not let a stale load-more failure touch the current board', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: { payload: { stages: boardStages() } },
      });
      await store.fetchBoard(5);

      const pendingPage = deferred();
      CrmPipelineBoardAPI.get.mockImplementationOnce(() => pendingPage.promise);
      const pending = store.loadMoreBoardStage(5, 1);

      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: {
          payload: {
            stages: [
              {
                id: 99,
                name: 'Other',
                stage_type: 'open',
                meta: { count: 1, page: 1, has_more: false },
                deals: [{ id: 500, pipeline_stage_id: 99 }],
              },
            ],
          },
        },
      });
      await store.fetchBoard(9);

      pendingPage.reject({ response: { data: { message: 'Old failure' } } });
      await pending;

      expect(store.getBoardStageMeta(99)).toMatchObject({
        error: null,
        isLoading: false,
      });
      expect(store.getBoardStageMeta(1)).toBeNull();
    });

    it('preserves a locally adjusted count when a load-more response arrives', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: { payload: { stages: boardStages() } },
      });
      await store.fetchBoard(5);

      const pendingPage = deferred();
      CrmPipelineBoardAPI.get.mockImplementationOnce(() => pendingPage.promise);
      const pending = store.loadMoreBoardStage(5, 1);

      // A deal moves out of column 1 while the page is in flight.
      CrmDealsAPI.move.mockResolvedValue({
        data: { payload: { id: 10, pipeline_stage_id: 2, status: 'open' } },
      });
      await store.move(10, { pipelineStageId: 2 });
      expect(store.getBoardStageMeta(1).count).toBe(29);

      // The response predates the move and still reports the old total.
      pendingPage.resolve({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                meta: { count: 30, page: 2, has_more: true },
                deals: [{ id: 11, name: 'D3', pipeline_stage_id: 1 }],
              },
            ],
          },
        },
      });
      await pending;

      // The local total wins; pagination metadata still advances.
      expect(store.getBoardStageMeta(1).count).toBe(29);
      expect(store.getBoardStageMeta(1)).toMatchObject({
        page: 2,
        hasMore: true,
      });
      expect(store.getDeals.map(deal => deal.id)).toEqual([10, 20, 11]);
    });

    it('applies the server count when no local mutation happened during load more', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: { payload: { stages: boardStages() } },
      });
      await store.fetchBoard(5);

      const pendingPage = deferred();
      CrmPipelineBoardAPI.get.mockImplementationOnce(() => pendingPage.promise);
      const pending = store.loadMoreBoardStage(5, 1);

      pendingPage.resolve({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                meta: { count: 31, page: 2, has_more: true },
                deals: [{ id: 11, name: 'D3', pipeline_stage_id: 1 }],
              },
            ],
          },
        },
      });
      await pending;

      expect(store.getBoardStageMeta(1).count).toBe(31);
    });

    it('keeps every loaded and mutated card when a terminal load more coincides with a mutation', async () => {
      // Column 1 already has more pages (26 on the server, 25 loaded).
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                name: 'Qualify',
                stage_type: 'open',
                meta: { count: 26, page: 1, has_more: true },
                deals: Array.from({ length: 25 }, (_, i) => ({
                  id: i + 1,
                  pipeline_stage_id: 1,
                })),
              },
              {
                id: 2,
                name: 'Proposal',
                stage_type: 'open',
                meta: { count: 0, page: 1, has_more: false },
                deals: [],
              },
            ],
          },
        },
      });
      await store.fetchBoard(5);
      expect(store.getBoardStageMeta(1).hasMore).toBe(true);

      const pendingPage = deferred();
      CrmPipelineBoardAPI.get.mockImplementationOnce(() => pendingPage.promise);
      const pending = store.loadMoreBoardStage(5, 1);

      // A deal is created in column 1 while page 2 is in flight.
      CrmDealsAPI.create.mockResolvedValue({
        data: { payload: { id: 100, pipeline_stage_id: 1, status: 'open' } },
      });
      await store.create({ name: 'New', pipelineId: 5, pipelineStageId: 1 });
      expect(store.getBoardStageMeta(1).count).toBe(27);

      // The server counted before the create and reports this as the last page.
      pendingPage.resolve({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                meta: { count: 26, page: 2, has_more: false },
                deals: [{ id: 26, pipeline_stage_id: 1 }],
              },
            ],
          },
        },
      });
      await pending;

      // Terminal pagination is accepted and, crucially, no card is lost: the
      // locally created deal and the fetched last page are both present, and the
      // preserved count matches the rendered cards. Hiding Load more is correct.
      expect(store.getBoardStageMeta(1).hasMore).toBe(false);
      expect(store.getBoardStageMeta(1).count).toBe(27);
      const ids = store.getDeals.map(deal => deal.id);
      expect(ids).toContain(100);
      expect(ids).toContain(26);
      expect(ids).toHaveLength(27);
    });

    it('does not resurrect a deal deleted while its load-more page was in flight', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                name: 'Qualify',
                stage_type: 'open',
                meta: { count: 3, page: 1, has_more: true },
                deals: [
                  { id: 10, pipeline_stage_id: 1 },
                  { id: 50, pipeline_stage_id: 1 },
                ],
              },
            ],
          },
        },
      });
      await store.fetchBoard(5);

      const pendingPage = deferred();
      CrmPipelineBoardAPI.get.mockImplementationOnce(() => pendingPage.promise);
      const pending = store.loadMoreBoardStage(5, 1);

      // The user deletes deal 50 before the page comes back.
      CrmDealsAPI.delete.mockResolvedValue({ data: {} });
      await store.delete(50);
      expect(store.getDealById(50)).toBeNull();

      // The stale page still carries the deleted deal alongside a new one.
      pendingPage.resolve({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                meta: { count: 3, page: 2, has_more: false },
                deals: [
                  { id: 50, pipeline_stage_id: 1 },
                  { id: 60, pipeline_stage_id: 1 },
                ],
              },
            ],
          },
        },
      });
      await pending;

      const ids = store.getDeals.map(deal => deal.id);
      expect(ids).not.toContain(50);
      expect(ids).toContain(60);
      expect(store.getBoardStageMeta(1).count).toBe(2);
    });

    it('scopes a delete to its own column during another column load more', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                name: 'Qualify',
                stage_type: 'open',
                meta: { count: 3, page: 1, has_more: true },
                deals: [{ id: 10, pipeline_stage_id: 1 }],
              },
              {
                id: 2,
                name: 'Proposal',
                stage_type: 'open',
                meta: { count: 2, page: 1, has_more: false },
                deals: [
                  { id: 20, pipeline_stage_id: 2 },
                  { id: 21, pipeline_stage_id: 2 },
                ],
              },
            ],
          },
        },
      });
      await store.fetchBoard(5);

      const pendingPage = deferred();
      CrmPipelineBoardAPI.get.mockImplementationOnce(() => pendingPage.promise);
      const pending = store.loadMoreBoardStage(5, 1);

      // A deal in column 2 is deleted while column 1 loads more.
      CrmDealsAPI.delete.mockResolvedValue({ data: {} });
      await store.delete(21);

      pendingPage.resolve({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                meta: { count: 3, page: 2, has_more: false },
                deals: [{ id: 11, pipeline_stage_id: 1 }],
              },
            ],
          },
        },
      });
      await pending;

      // Column 1 still appends its own page; the column 2 delete is contained.
      expect(store.getDeals.map(deal => deal.id)).toEqual([10, 20, 11]);
      expect(store.getBoardStageMeta(1).count).toBe(3);
      expect(store.getBoardStageMeta(2).count).toBe(1);
    });

    it('forgets tombstones after a fresh board load', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                name: 'Qualify',
                stage_type: 'open',
                meta: { count: 2, page: 1, has_more: true },
                deals: [{ id: 50, pipeline_stage_id: 1 }],
              },
            ],
          },
        },
      });
      await store.fetchBoard(5);

      CrmDealsAPI.delete.mockResolvedValue({ data: {} });
      await store.delete(50);
      expect(store.removedDealIds).toEqual([50]);

      // A new board load clears the tombstones for the next session.
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                name: 'Qualify',
                stage_type: 'open',
                meta: { count: 2, page: 1, has_more: true },
                deals: [{ id: 10, pipeline_stage_id: 1 }],
              },
            ],
          },
        },
      });
      await store.fetchBoard(5);
      expect(store.removedDealIds).toEqual([]);

      const pendingPage = deferred();
      CrmPipelineBoardAPI.get.mockImplementationOnce(() => pendingPage.promise);
      const pending = store.loadMoreBoardStage(5, 1);

      pendingPage.resolve({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                meta: { count: 2, page: 2, has_more: false },
                deals: [{ id: 50, pipeline_stage_id: 1 }],
              },
            ],
          },
        },
      });
      await pending;

      // No tombstone survives the refetch, so the id is no longer filtered.
      expect(store.getDeals.map(deal => deal.id)).toContain(50);
    });

    it('keeps a mutation in one column from disturbing another column', async () => {
      CrmPipelineBoardAPI.get.mockResolvedValueOnce({
        data: { payload: { stages: boardStages() } },
      });
      await store.fetchBoard(5);

      const pendingPage = deferred();
      CrmPipelineBoardAPI.get.mockImplementationOnce(() => pendingPage.promise);
      const pending = store.loadMoreBoardStage(5, 1);

      // A deal is created in column 2 while column 1 loads more.
      CrmDealsAPI.create.mockResolvedValue({
        data: { payload: { id: 30, pipeline_stage_id: 2, status: 'open' } },
      });
      await store.create({ name: 'New', pipelineId: 5, pipelineStageId: 2 });
      expect(store.getBoardStageMeta(2).count).toBe(2);

      pendingPage.resolve({
        data: {
          payload: {
            stages: [
              {
                id: 1,
                meta: { count: 30, page: 2, has_more: true },
                deals: [{ id: 11, name: 'D3', pipeline_stage_id: 1 }],
              },
            ],
          },
        },
      });
      await pending;

      // Column 1 saw no mutation, so its server count is accepted untouched.
      expect(store.getBoardStageMeta(1).count).toBe(30);
      expect(store.getBoardStageMeta(2).count).toBe(2);
    });
  });

  describe('suggestFields', () => {
    it('returns the camelized suggestions without touching the records', async () => {
      CrmDealsAPI.suggest.mockResolvedValue({
        data: {
          payload: {
            suggestions: {
              value: '45000.0',
              expected_close_date: '2026-12-20',
              probability: 60,
              source: 'Referral',
            },
          },
        },
      });

      const suggestions = await store.suggestFields(9);

      expect(CrmDealsAPI.suggest).toHaveBeenCalledWith(9);
      expect(suggestions).toEqual({
        value: '45000.0',
        expectedCloseDate: '2026-12-20',
        probability: 60,
        source: 'Referral',
      });
      expect(store.records).toEqual([]);
    });

    it('clears the flag and rethrows the error on failure', async () => {
      CrmDealsAPI.suggest.mockRejectedValue({
        response: { data: { message: 'nope' } },
      });

      await expect(store.suggestFields(9)).rejects.toThrow('nope');
      expect(store.getUIFlags.suggestingFields).toBe(false);
    });
  });
});
