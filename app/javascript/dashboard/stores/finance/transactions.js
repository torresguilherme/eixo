import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import FinanceTransactionsAPI from 'dashboard/api/finance/transactions';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelize = data => camelcaseKeys(data || {}, { deep: true });

const normalizeMeta = meta => ({
  count: Number(meta?.count) || 0,
  currentPage: Number(meta?.current_page) || 1,
});

const EMPTY_SIDE = {
  planned: 0,
  paid: 0,
  total: 0,
  plannedCount: 0,
  overdue: 0,
  overdueCount: 0,
};

const EMPTY_SUMMARY = {
  period: { startDate: null, endDate: null },
  currency: '',
  mixedCurrency: false,
  availableCurrencies: [],
  income: EMPTY_SIDE,
  expense: EMPTY_SIDE,
  balance: { income: 0, expense: 0, total: 0, realized: 0, projected: 0 },
  byAccount: [],
};

export const useFinanceTransactionsStore = defineStore('financeTransactions', {
  state: () => ({
    records: [],
    meta: { count: 0, currentPage: 1 },
    summary: EMPTY_SUMMARY,
    uiFlags: {
      fetchingList: false,
      fetchingSummary: false,
      creatingItem: false,
      updatingItem: false,
      deletingItem: false,
      exporting: false,
    },
  }),

  getters: {
    getTransactions: state => state.records,
    getMeta: state => state.meta,
    getSummary: state => state.summary,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertTransaction(transaction) {
      const index = this.records.findIndex(
        record => record.id === transaction.id
      );
      if (index === -1) this.records.push(transaction);
      else this.records[index] = transaction;
    },

    removeTransaction(id) {
      this.records = this.records.filter(record => record.id !== Number(id));
    },

    async get(params = {}, { signal } = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await FinanceTransactionsAPI.get(params, { signal });
        signal?.throwIfAborted();
        this.records = camelize(data.payload || []);
        this.meta = normalizeMeta(data.meta);
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingList: false });
      }
    },

    async fetchSummary(params = {}) {
      this.setUIFlag({ fetchingSummary: true });
      try {
        const { data } = await FinanceTransactionsAPI.summary(params);
        this.summary = { ...EMPTY_SUMMARY, ...camelize(data.payload) };
        return this.summary;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingSummary: false });
      }
    },

    async create(payload) {
      this.setUIFlag({ creatingItem: true });
      try {
        const { data } = await FinanceTransactionsAPI.create(payload);
        const transaction = camelize(data.payload);
        this.upsertTransaction(transaction);
        return transaction;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update(id, payload) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await FinanceTransactionsAPI.update(id, payload);
        const transaction = camelize(data.payload);
        this.upsertTransaction(transaction);
        return transaction;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async refund(id, refund) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await FinanceTransactionsAPI.refund(id, refund);
        return camelize(data.payload);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async exportCsv(params = {}) {
      this.setUIFlag({ exporting: true });
      try {
        const { data } = await FinanceTransactionsAPI.export(params);
        return data;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ exporting: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await FinanceTransactionsAPI.delete(id);
        this.removeTransaction(id);
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingItem: false });
      }
    },
  },
});
