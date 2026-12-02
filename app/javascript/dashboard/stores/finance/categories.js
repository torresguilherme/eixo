import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import FinanceCategoriesAPI from 'dashboard/api/finance/categories';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelize = data => camelcaseKeys(data || {}, { deep: true });

export const useFinanceCategoriesStore = defineStore('financeCategories', {
  state: () => ({
    records: [],
    uiFlags: {
      fetchingList: false,
      creatingItem: false,
      updatingItem: false,
      deletingItem: false,
    },
  }),

  getters: {
    getCategories: state => state.records,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertCategory(financeCategory) {
      const index = this.records.findIndex(
        record => record.id === financeCategory.id
      );
      if (index === -1) this.records.push(financeCategory);
      else this.records[index] = financeCategory;
    },

    removeCategory(id) {
      this.records = this.records.filter(record => record.id !== Number(id));
    },

    async get(params = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await FinanceCategoriesAPI.get(params);
        this.records = camelize(data.payload || []);
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingList: false });
      }
    },

    async create(payload) {
      this.setUIFlag({ creatingItem: true });
      try {
        const { data } = await FinanceCategoriesAPI.create(payload);
        const financeCategory = camelize(data.payload);
        this.upsertCategory(financeCategory);
        return financeCategory;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update(id, payload) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await FinanceCategoriesAPI.update(id, payload);
        const financeCategory = camelize(data.payload);
        this.upsertCategory(financeCategory);
        return financeCategory;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await FinanceCategoriesAPI.delete(id);
        this.removeCategory(id);
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingItem: false });
      }
    },
  },
});
