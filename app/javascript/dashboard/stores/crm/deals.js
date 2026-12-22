import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import {
  CRM_DEALS_PER_PAGE,
  CRM_DEALS_MAX_PAGES,
  CRM_UNASSIGNED,
} from 'dashboard/helper/crm/constants';
import {
  buildDealCreateParams,
  buildDealUpdateParams,
  buildMoveParams,
  buildCloseParams,
  buildReopenParams,
} from 'dashboard/helper/crm/dealPayload';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelizeDeal = data =>
  camelcaseKeys(data || {}, { deep: true, stopPaths: ['custom_attributes'] });

const buildQueryParams = (filters = {}) => {
  const params = { page: filters.page || 1 };
  if (filters.pipelineId) params.pipeline_id = filters.pipelineId;
  if (filters.pipelineStageId)
    params.pipeline_stage_id = filters.pipelineStageId;
  if (filters.status) params.status = filters.status;
  if (filters.assigneeId === CRM_UNASSIGNED) {
    params.assignment = CRM_UNASSIGNED;
  } else if (filters.assigneeId) {
    params.assignee_id = filters.assigneeId;
  }
  if (filters.contactId) params.contact_id = filters.contactId;
  if (filters.search) params.q = filters.search;
  if (filters.from) params.from = filters.from;
  if (filters.to) params.to = filters.to;
  if (filters.sort) params.sort = filters.sort;
  if (filters.customFieldId && filters.customFieldValue !== '') {
    params.custom_field_id = filters.customFieldId;
    params.custom_field_value = filters.customFieldValue;
  }
  return params;
};

const buildSummaryParams = (filters = {}) => {
  const params = {};
  if (filters.pipelineId) params.pipeline_id = filters.pipelineId;
  if (filters.currency) params.currency = filters.currency;
  if (filters.from) params.from = filters.from;
  if (filters.to) params.to = filters.to;
  // The period is in the viewer's days: let the server use their time zone.
  if (filters.from || filters.to) {
    const timezone = Intl.DateTimeFormat().resolvedOptions().timeZone;
    if (timezone) params.timezone = timezone;
  }
  return params;
};

const normalizeMeta = meta => ({
  totalCount: Number(meta?.count) || 0,
  page: Number(meta?.current_page) || 1,
});

export const useCrmDealsStore = defineStore('crmDeals', {
  state: () => ({
    records: [],
    meta: { totalCount: 0, page: 1 },
    // Aggregated metrics served by the deals/summary endpoint.
    summary: null,
    activeDealId: null,
    uiFlags: {
      fetchingList: false,
      fetchingItem: false,
      fetchingSummary: false,
      creatingItem: false,
      updatingItem: false,
      deletingItem: false,
      movingItem: false,
      closingItem: false,
      reopeningItem: false,
      reorderingItem: false,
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
    getSummary: state => state.summary,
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

    async get(filters = {}, { silent = false, signal } = {}) {
      if (!silent) this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await CrmDealsAPI.get(buildQueryParams(filters), {
          signal,
        });
        signal?.throwIfAborted();
        this.records = camelizeDeal(data.payload || []);
        this.meta = normalizeMeta(data.meta);
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        if (!silent) this.setUIFlag({ fetchingList: false });
      }
    },

    // Walks the paginated list to load every deal of a filter (the kanban
    // board needs the whole pipeline, not just the first page). Capped by
    // CRM_DEALS_MAX_PAGES so an oversized pipeline cannot hang the board.
    async fetchAll(filters = {}, { silent = false } = {}) {
      if (!silent) this.setUIFlag({ fetchingList: true });
      try {
        const all = [];
        let meta;
        let page = 1;
        let more = true;

        while (more && page <= CRM_DEALS_MAX_PAGES) {
          // eslint-disable-next-line no-await-in-loop
          const { data } = await CrmDealsAPI.get(
            buildQueryParams({ ...filters, page })
          );
          const pageDeals = data.payload || [];
          if (page === 1) meta = normalizeMeta(data.meta);
          all.push(...camelizeDeal(pageDeals));
          more = pageDeals.length === CRM_DEALS_PER_PAGE;
          page += 1;
        }

        this.records = all;
        this.meta = meta;
        return all;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        if (!silent) this.setUIFlag({ fetchingList: false });
      }
    },

    async fetchSummary(filters = {}, { silent = false } = {}) {
      if (!silent) this.setUIFlag({ fetchingSummary: true });
      try {
        const { data } = await CrmDealsAPI.summary(buildSummaryParams(filters));
        this.summary = camelcaseKeys(data.payload || {}, { deep: true });
        return this.summary;
      } catch (error) {
        this.summary = null;
        return throwErrorMessage(error);
      } finally {
        if (!silent) this.setUIFlag({ fetchingSummary: false });
      }
    },

    async reorder({ pipelineStageId, dealIds }) {
      this.setUIFlag({ reorderingItem: true });
      try {
        await CrmDealsAPI.reorder({
          pipeline_stage_id: pipelineStageId,
          deal_ids: dealIds,
        });
        this.applyOrder(pipelineStageId, dealIds);
        return dealIds;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ reorderingItem: false });
      }
    },

    // Re-sorts the local records so a board rebuild keeps the manual order.
    // Sorting by (position, id) preserves the relative order within every
    // stage because each stage has its own 0..n positions.
    applyOrder(pipelineStageId, dealIds) {
      const positions = new Map(
        dealIds.map((dealId, index) => [Number(dealId), index])
      );
      this.records = this.records
        .map(record =>
          positions.has(record.id)
            ? { ...record, position: positions.get(record.id) }
            : record
        )
        .sort((a, b) => (a.position ?? 0) - (b.position ?? 0) || a.id - b.id);
    },

    async show(id) {
      this.setUIFlag({ fetchingItem: true });
      try {
        const { data } = await CrmDealsAPI.show(id);
        const deal = camelizeDeal(data.payload);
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
        const deal = camelizeDeal(data.payload);
        this.upsertDeal(deal);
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
        const deal = camelizeDeal(data.payload);
        this.upsertDeal(deal);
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
        await CrmDealsAPI.delete(id);
        this.removeDeal(id);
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
        const deal = camelizeDeal(data.payload);
        this.upsertDeal(deal);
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
        const deal = camelizeDeal(data.payload);
        this.upsertDeal(deal);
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
        const deal = camelizeDeal(data.payload);
        this.upsertDeal(deal);
        return deal;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ reopeningItem: false });
      }
    },
  },
});
