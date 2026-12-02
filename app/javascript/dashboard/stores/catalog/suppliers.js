import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CatalogSuppliersAPI from 'dashboard/api/catalog/suppliers';
import { buildSupplierParams } from 'dashboard/helper/catalog/productPayload';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelizeSupplier = data => camelcaseKeys(data || {}, { deep: true });

export const useCatalogSuppliersStore = defineStore('catalogSuppliers', {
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
    getSuppliers: state => state.records,
    getSupplierById: state => id =>
      state.records.find(supplier => supplier.id === Number(id)) || null,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertSupplier(supplier) {
      const index = this.records.findIndex(record => record.id === supplier.id);
      if (index === -1) this.records.push(supplier);
      else this.records[index] = supplier;
    },

    async get({ silent = false } = {}) {
      if (!silent) this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await CatalogSuppliersAPI.get();
        this.records = camelizeSupplier(data.payload || []);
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
        const { data } = await CatalogSuppliersAPI.create(
          buildSupplierParams(form)
        );
        const supplier = camelizeSupplier(data.payload);
        this.upsertSupplier(supplier);
        return supplier;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update({ id, ...form }) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await CatalogSuppliersAPI.update(
          id,
          buildSupplierParams(form)
        );
        const supplier = camelizeSupplier(data.payload);
        this.upsertSupplier(supplier);
        return supplier;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await CatalogSuppliersAPI.delete(id);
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
