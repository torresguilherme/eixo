import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import PixChargesAPI from 'dashboard/api/pix/charges';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelizeCharge = data => camelcaseKeys(data || {}, { deep: true });

const normalizeMeta = meta => ({
  count: Number(meta?.count) || 0,
  currentPage: Number(meta?.current_page) || 1,
});

export const usePixChargesStore = defineStore('pixCharges', {
  state: () => ({
    records: [],
    meta: { count: 0, currentPage: 1 },
    uiFlags: {
      fetchingList: false,
      fetchingItem: false,
      creatingItem: false,
      updatingItem: false,
      deletingItem: false,
    },
  }),

  getters: {
    getCharges: state => state.records,
    getChargeById: state => id =>
      state.records.find(charge => charge.id === Number(id)) || null,
    getMeta: state => state.meta,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertCharge(charge) {
      const index = this.records.findIndex(record => record.id === charge.id);
      if (index === -1) this.records.push(charge);
      else this.records[index] = charge;
    },

    removeCharge(id) {
      this.records = this.records.filter(record => record.id !== Number(id));
    },

    async get(params = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await PixChargesAPI.get(params);
        this.records = camelizeCharge(data.payload || []);
        this.meta = normalizeMeta(data.meta);
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingList: false });
      }
    },

    async getById(id) {
      this.setUIFlag({ fetchingItem: true });
      try {
        const { data } = await PixChargesAPI.show(id);
        const charge = camelizeCharge(data.payload);
        this.upsertCharge(charge);
        return charge;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingItem: false });
      }
    },

    async create(payload) {
      this.setUIFlag({ creatingItem: true });
      try {
        const { data } = await PixChargesAPI.create(payload);
        const charge = camelizeCharge(data.payload);
        this.upsertCharge(charge);
        return charge;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update(id, payload) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await PixChargesAPI.update(id, payload);
        const charge = camelizeCharge(data.payload);
        this.upsertCharge(charge);
        return charge;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async updateStatus(id, status) {
      return this.update(id, { pix_charge: { status } });
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await PixChargesAPI.delete(id);
        this.removeCharge(id);
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingItem: false });
      }
    },
  },
});
