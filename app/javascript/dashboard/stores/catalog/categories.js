import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CatalogCategoriesAPI from 'dashboard/api/catalog/categories';
import { buildCategoryParams } from 'dashboard/helper/catalog/productPayload';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelizeCategory = data => camelcaseKeys(data || {}, { deep: true });

export const useCatalogCategoriesStore = defineStore('catalogCategories', {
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
    getCategoryById: state => id =>
      state.records.find(category => category.id === Number(id)) || null,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertCategory(category) {
      const index = this.records.findIndex(record => record.id === category.id);
      if (index === -1) this.records.push(category);
      else this.records[index] = category;
    },

    async get({ silent = false } = {}) {
      if (!silent) this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await CatalogCategoriesAPI.get();
        this.records = camelizeCategory(data.payload || []);
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        if (!silent) this.setUIFlag({ fetchingList: false });
      }
    },

    async ensureLoaded() {
      if (this.records.length) return this.records;
      return this.get();
    },

    async create(form) {
      this.setUIFlag({ creatingItem: true });
      try {
        const { data } = await CatalogCategoriesAPI.create(
          buildCategoryParams(form)
        );
        const category = camelizeCategory(data.payload);
        this.upsertCategory(category);
        return category;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update({ id, ...form }) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await CatalogCategoriesAPI.update(
          id,
          buildCategoryParams(form)
        );
        const category = camelizeCategory(data.payload);
        this.upsertCategory(category);
        return category;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await CatalogCategoriesAPI.delete(id);
        this.records = this.records.filter(record => record.id !== Number(id));
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingItem: false });
      }
    },
  },
});
