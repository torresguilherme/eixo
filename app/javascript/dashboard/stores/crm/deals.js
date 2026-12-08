import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import CrmPipelineBoardAPI from 'dashboard/api/crm/pipelineBoard';
import {
  buildDealCreateParams,
  buildDealUpdateParams,
  buildMoveParams,
  buildCloseParams,
  buildReopenParams,
} from 'dashboard/helper/crm/dealPayload';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelize = data =>
  camelcaseKeys(data || {}, { deep: true, stopPaths: ['custom_attributes'] });

const buildQueryParams = (filters = {}) => {
  const params = { page: filters.page || 1 };
  if (filters.pipelineId) params.pipeline_id = filters.pipelineId;
  if (filters.pipelineStageId)
    params.pipeline_stage_id = filters.pipelineStageId;
  if (filters.status) params.status = filters.status;
  if (filters.assigneeId) params.assignee_id = filters.assigneeId;
  if (filters.contactId) params.contact_id = filters.contactId;
  return params;
};

// The metrics endpoint accepts a pipeline and an optional date range; the
// backend scopes everything to the current account.
const buildMetricsQueryParams = (filters = {}) => {
  const params = {};
  if (filters.pipelineId) params.pipeline_id = filters.pipelineId;
  if (filters.from) params.from = filters.from;
  if (filters.to) params.to = filters.to;
  return params;
};

const normalizeMeta = meta => ({
  totalCount: Number(meta?.count) || 0,
  page: Number(meta?.current_page) || 1,
});

const buildBoardQueryParams = (filters = {}) => {
  const params = {};
  if (filters.pipelineStageId)
    params.pipeline_stage_id = filters.pipelineStageId;
  if (filters.status) params.status = filters.status;
  if (filters.assigneeId) params.assignee_id = filters.assigneeId;
  if (filters.contactId) params.contact_id = filters.contactId;
  if (filters.page) params.page = filters.page;
  return params;
};

// Per-stage metadata returned by the board endpoint, keyed by stage id. The
// count is the true total for the stage (not just the loaded page), so columns
// can show an accurate header and know whether more pages exist.
const normalizeStageMeta = stage => ({
  count: Number(stage?.meta?.count) || 0,
  page: Number(stage?.meta?.page) || 1,
  hasMore: Boolean(stage?.meta?.has_more),
});

const boardErrorMessage = error =>
  error?.response?.data?.message || error?.message || null;

export const useCrmDealsStore = defineStore('crmDeals', {
  state: () => ({
    records: [],
    meta: { totalCount: 0, page: 1 },
    // Independent per-column pagination state for the Kanban board, keyed by
    // stage id. Each entry tracks the loaded page, total count, whether more
    // pages exist and the column's own loading/error state.
    boardMeta: {},
    // Monotonic version of the active board request. Every fetchBoard bumps it
    // so any in-flight load-more for a previous pipeline can detect that its
    // response is stale and discard it instead of polluting the new board.
    boardRequestVersion: 0,
    // The pipeline the board currently displays. Paired with the version above
    // to reject late responses from a pipeline that is no longer active.
    boardPipelineId: null,
    // Ids of deals deleted locally. A load-more page computed before the delete
    // can still carry them, so filtering against this set stops deleted cards
    // from reappearing. Deal ids are globally unique, an id that was deleted
    // never comes back from the server, and the set is cleared on every
    // fetchBoard, so it never leaks into a later board load.
    removedDealIds: [],
    // Aggregated dashboard metrics (summary, currency/stage/assignee
    // breakdowns) as returned by the backend metrics endpoint. Null until the
    // first successful load; a failed load resets it to null so stale figures
    // are never shown as if they belonged to the current filters.
    metrics: null,
    metricsError: null,
    activeDealId: null,
    uiFlags: {
      fetchingList: false,
      fetchingBoard: false,
      fetchingItem: false,
      creatingItem: false,
      updatingItem: false,
      deletingItem: false,
      movingItem: false,
      closingItem: false,
      reopeningItem: false,
      fetchingMetrics: false,
      suggestingFields: false,
    },
  }),

  getters: {
    getDeals: state => state.records,
    getDealById: state => id =>
      state.records.find(deal => deal.id === Number(id)) || null,
    getActiveDeal() {
      return this.records.find(deal => deal.id === this.activeDealId) || null;
    },
    getMeta: state => state.meta,
    getBoardMeta: state => state.boardMeta,
    getBoardStageMeta: state => stageId =>
      state.boardMeta[Number(stageId)] || null,
    getMetrics: state => state.metrics,
    getMetricsError: state => state.metricsError,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    setActiveDealId(id) {
      this.activeDealId = id ? Number(id) : null;
    },

    upsertDeal(deal) {
      const index = this.records.findIndex(record => record.id === deal.id);
      if (index === -1) this.records.push(deal);
      else this.records[index] = deal;
    },

    removeDeal(id) {
      this.records = this.records.filter(record => record.id !== Number(id));
    },

    // Remembers a deleted deal so a page that was built before the delete can
    // no longer reintroduce it through load-more.
    markDealRemoved(id) {
      const numericId = Number(id);
      if (this.removedDealIds.includes(numericId)) return;
      this.removedDealIds = [...this.removedDealIds, numericId];
    },

    // Keeps a column's true total in step with local mutations (create, move,
    // delete). A no-op when the board is not loaded, so other pages that use
    // this store for the paginated list are unaffected. Each change bumps the
    // column's mutation version so an in-flight load-more can tell that the
    // count moved after its request started.
    adjustBoardCount(stageId, delta) {
      const key = Number(stageId);
      const meta = this.boardMeta[key];
      if (!meta || !delta) return;
      this.boardMeta = {
        ...this.boardMeta,
        [key]: {
          ...meta,
          count: Math.max(0, meta.count + delta),
          mutationVersion: (meta.mutationVersion || 0) + 1,
        },
      };
    },

    // Moves a column's true total when a deal changes stage, so the source and
    // target headers stay correct until the next board refetch.
    syncBoardStageCount(previous, deal) {
      if (!previous || previous.pipelineStageId === deal.pipelineStageId)
        return;
      this.adjustBoardCount(previous.pipelineStageId, -1);
      this.adjustBoardCount(deal.pipelineStageId, 1);
    },

    async get(filters = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await CrmDealsAPI.get(buildQueryParams(filters));
        this.records = camelize(data.payload || []);
        this.meta = normalizeMeta(data.meta);
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingList: false });
      }
    },

    // Loads the Kanban board: the first page of every stage in one request. The
    // flat `records` list still feeds the board's client-side grouping, while
    // `boardMeta` holds the independent per-column pagination state.
    async fetchBoard(pipelineId, filters = {}) {
      // Invalidate every earlier board request before we clear local state, so
      // a late response from the previous pipeline can never repopulate it.
      const requestVersion = this.boardRequestVersion + 1;
      this.boardRequestVersion = requestVersion;
      this.boardPipelineId = Number(pipelineId);
      this.setUIFlag({ fetchingBoard: true });
      this.boardMeta = {};
      this.records = [];
      // A fresh board load starts from the server's truth, so tombstones from
      // the previous session must not filter its pages.
      this.removedDealIds = [];
      try {
        const { data } = await CrmPipelineBoardAPI.get(
          pipelineId,
          buildBoardQueryParams(filters)
        );
        if (requestVersion !== this.boardRequestVersion) return [];
        const stages = data.payload?.stages || [];
        const deals = [];
        const boardMeta = {};

        stages.forEach(stage => {
          (stage.deals || []).forEach(deal => deals.push(camelize(deal)));
          boardMeta[stage.id] = {
            ...normalizeStageMeta(stage),
            mutationVersion: 0,
            isLoading: false,
            error: null,
          };
        });

        this.records = deals;
        this.boardMeta = boardMeta;
        return deals;
      } catch (error) {
        if (requestVersion !== this.boardRequestVersion) return [];
        return throwErrorMessage(error);
      } finally {
        if (requestVersion === this.boardRequestVersion) {
          this.setUIFlag({ fetchingBoard: false });
        }
      }
    },

    // Appends the next page of a single column without disturbing the others.
    // Duplicate cards and overlapping requests are ignored, and a failure is
    // kept on the column so its Load more control can offer a retry.
    async loadMoreBoardStage(pipelineId, stageId) {
      const key = Number(stageId);
      const current = this.boardMeta[key];
      if (!current || current.isLoading || !current.hasMore) return [];

      // Snapshot the board version, active pipeline and the column's mutation
      // version up front. A fetchBoard or a local mutation while we await will
      // change one of them and tell us how to treat the response.
      const requestVersion = this.boardRequestVersion;
      const activePipelineId = this.boardPipelineId;
      const mutationVersionAtStart = current.mutationVersion || 0;

      const nextPage = (current.page || 1) + 1;
      this.boardMeta = {
        ...this.boardMeta,
        [key]: { ...current, isLoading: true, error: null },
      };

      const isStale = () =>
        requestVersion !== this.boardRequestVersion ||
        activePipelineId !== this.boardPipelineId;

      try {
        const { data } = await CrmPipelineBoardAPI.get(
          pipelineId,
          buildBoardQueryParams({ pipelineStageId: key, page: nextPage })
        );
        // A switched pipeline or a newer fetchBoard owns the board now: drop
        // this response entirely, including its metadata and deals.
        if (isStale()) return [];

        const stage = (data.payload?.stages || [])[0];
        const existingIds = new Set(this.records.map(record => record.id));
        const removedIds = new Set(this.removedDealIds);
        const newDeals = (stage?.deals || [])
          .map(camelize)
          .filter(
            deal => !existingIds.has(deal.id) && !removedIds.has(deal.id)
          );

        const serverMeta = normalizeStageMeta(stage);
        const latest = this.boardMeta[key] || current;
        // A create/delete/move bumped the column while we were fetching, so the
        // server total predates it. Keep the local count but still adopt the
        // server's page/hasMore, which describe where the next page starts.
        const mutatedWhileLoading =
          (latest.mutationVersion || 0) !== mutationVersionAtStart;

        this.records = [...this.records, ...newDeals];
        this.boardMeta = {
          ...this.boardMeta,
          [key]: {
            ...serverMeta,
            count: mutatedWhileLoading ? latest.count : serverMeta.count,
            mutationVersion: latest.mutationVersion || mutationVersionAtStart,
            isLoading: false,
            error: null,
          },
        };
        return newDeals;
      } catch (error) {
        // A stale failure must not surface on the current board's column.
        if (isStale()) return [];
        const latest = this.boardMeta[key] || current;
        this.boardMeta = {
          ...this.boardMeta,
          [key]: {
            ...latest,
            isLoading: false,
            error: boardErrorMessage(error),
          },
        };
        return [];
      }
    },

    // Loads the dashboard metrics aggregated on the backend. Any pipeline or
    // period change goes through here so the figures always match the current
    // filters; on failure the previous metrics are cleared so stale numbers are
    // never shown as if they belonged to the new request.
    async fetchMetrics(filters = {}) {
      this.setUIFlag({ fetchingMetrics: true });
      this.metrics = null;
      this.metricsError = null;
      try {
        const { data } = await CrmDealsAPI.metrics(
          buildMetricsQueryParams(filters)
        );
        this.metrics = camelize(data.payload);
        return this.metrics;
      } catch (error) {
        this.metricsError =
          error?.response?.data?.message || error?.message || null;
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingMetrics: false });
      }
    },

    async show(id) {
      this.setUIFlag({ fetchingItem: true });
      try {
        const { data } = await CrmDealsAPI.show(id);
        const deal = camelize(data.payload);
        this.upsertDeal(deal);
        this.setActiveDealId(id);
        return deal;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingItem: false });
      }
    },

    async create(form) {
      this.setUIFlag({ creatingItem: true });
      try {
        const { data } = await CrmDealsAPI.create(buildDealCreateParams(form));
        const deal = camelize(data.payload);
        this.upsertDeal(deal);
        this.adjustBoardCount(deal.pipelineStageId, 1);
        return deal;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update({ id, ...form }) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await CrmDealsAPI.update(
          id,
          buildDealUpdateParams(form)
        );
        const previous = this.getDealById(id);
        const deal = camelize(data.payload);
        this.upsertDeal(deal);
        this.syncBoardStageCount(previous, deal);
        return deal;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        const previous = this.getDealById(id);
        await CrmDealsAPI.delete(id);
        this.removeDeal(id);
        if (previous) this.adjustBoardCount(previous.pipelineStageId, -1);
        this.markDealRemoved(id);
        if (this.activeDealId === Number(id)) this.setActiveDealId(null);
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingItem: false });
      }
    },

    async move(id, params) {
      this.setUIFlag({ movingItem: true });
      try {
        const { data } = await CrmDealsAPI.move(id, buildMoveParams(params));
        const previous = this.getDealById(id);
        const deal = camelize(data.payload);
        this.upsertDeal(deal);
        this.syncBoardStageCount(previous, deal);
        return deal;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ movingItem: false });
      }
    },

    async close(id, params) {
      this.setUIFlag({ closingItem: true });
      try {
        const { data } = await CrmDealsAPI.close(id, buildCloseParams(params));
        const previous = this.getDealById(id);
        const deal = camelize(data.payload);
        this.upsertDeal(deal);
        this.syncBoardStageCount(previous, deal);
        return deal;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ closingItem: false });
      }
    },

    async reopen(id, params = {}) {
      this.setUIFlag({ reopeningItem: true });
      try {
        const { data } = await CrmDealsAPI.reopen(
          id,
          buildReopenParams(params)
        );
        const previous = this.getDealById(id);
        const deal = camelize(data.payload);
        this.upsertDeal(deal);
        this.syncBoardStageCount(previous, deal);
        return deal;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ reopeningItem: false });
      }
    },

    // Asks the backend for AI suggestions for a deal's fields. Nothing is stored:
    // the caller drops the values into the edit form for the rep to review.
    async suggestFields(id) {
      this.setUIFlag({ suggestingFields: true });
      try {
        const { data } = await CrmDealsAPI.suggest(id);
        return camelize(data.payload?.suggestions || {});
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ suggestingFields: false });
      }
    },
  },
});
