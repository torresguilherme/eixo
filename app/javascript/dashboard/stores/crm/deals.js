import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import {
  CRM_DEALS_PER_PAGE,
  CRM_METRICS_MAX_PAGES,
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
  if (filters.assigneeId) params.assignee_id = filters.assigneeId;
  if (filters.contactId) params.contact_id = filters.contactId;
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
    // The dashboard aggregates a bounded sample of the deals list. These flags
    // let the overview say whether that sample is complete or truncated.
    metricsTruncated: false,
    metricsTotalCount: 0,
    activeDealId: null,
    uiFlags: {
      fetchingList: false,
      fetchingItem: false,
      creatingItem: false,
      updatingItem: false,
      deletingItem: false,
      movingItem: false,
      closingItem: false,
      reopeningItem: false,
      fetchingMetrics: false,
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
    getMetricsTruncated: state => state.metricsTruncated,
    getMetricsTotalCount: state => state.metricsTotalCount,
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

    async get(filters = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await CrmDealsAPI.get(buildQueryParams(filters));
        this.records = camelizeDeal(data.payload || []);
        this.meta = normalizeMeta(data.meta);
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingList: false });
      }
    },

    // Walks the paginated list to build the dashboard dataset. The API has no
    // metrics endpoint and no per_page, so the walk is capped by
    // CRM_METRICS_MAX_PAGES and the result may be a partial sample: the caller
    // must use getMetricsTruncated to avoid presenting it as complete.
    async fetchAllDeals(filters = {}) {
      this.setUIFlag({ fetchingMetrics: true });
      try {
        const all = [];
        let page = 1;
        let more = true;
        let totalCount = 0;

        while (more && page <= CRM_METRICS_MAX_PAGES) {
          // eslint-disable-next-line no-await-in-loop
          const { data } = await CrmDealsAPI.get(
            buildQueryParams({ ...filters, page })
          );
          const pageDeals = data.payload || [];
          all.push(...camelizeDeal(pageDeals));
          totalCount = Number(data.meta?.count) || all.length;
          more = pageDeals.length === CRM_DEALS_PER_PAGE;
          page += 1;
        }

        this.metricsTotalCount = totalCount;
        this.metricsTruncated = all.length < totalCount;
        return all;
      } catch (error) {
        this.metricsTotalCount = 0;
        this.metricsTruncated = false;
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingMetrics: false });
      }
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
