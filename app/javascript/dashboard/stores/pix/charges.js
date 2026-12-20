import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import PixChargesAPI from 'dashboard/api/pix/charges';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelize = data => camelcaseKeys(data || {}, { deep: true });

const emptyReceiver = {
  pixKey: '',
  receiverName: '',
  receiverCity: '',
  configured: false,
};

const normalizeMeta = meta => ({
  count: Number(meta?.count) || 0,
  currentPage: Number(meta?.current_page) || 1,
});

export const usePixChargesStore = defineStore('pixCharges', {
  state: () => ({
    records: [],
    meta: { count: 0, currentPage: 1 },
    receiver: { ...emptyReceiver },
    webhookSecret: '',
    bacenWebhookUrl: '',
    uiFlags: {
      fetchingList: false,
      fetchingItem: false,
      creatingItem: false,
      updatingItem: false,
      deletingItem: false,
      fetchingReceiver: false,
      updatingReceiver: false,
    },
  }),

  getters: {
    getCharges: state => state.records,
    getChargeById: state => id =>
      state.records.find(charge => charge.id === Number(id)) || null,
    getMeta: state => state.meta,
    getUIFlags: state => state.uiFlags,
    getReceiver: state => state.receiver,
    getWebhookSecret: state => state.webhookSecret,
    getBacenWebhookUrl: state => state.bacenWebhookUrl,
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

    async get(params = {}, { signal } = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await PixChargesAPI.get(params, { signal });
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

    async getById(id) {
      this.setUIFlag({ fetchingItem: true });
      try {
        const { data } = await PixChargesAPI.show(id);
        const charge = camelize(data.payload);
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
        const charge = camelize(data.payload);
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
        const charge = camelize(data.payload);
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

    async fetchReceiver() {
      this.setUIFlag({ fetchingReceiver: true });
      try {
        const { data } = await PixChargesAPI.getReceiver();
        this.receiver = { ...emptyReceiver, ...camelize(data.payload) };
        return this.receiver;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingReceiver: false });
      }
    },

    async updateReceiver(payload) {
      this.setUIFlag({ updatingReceiver: true });
      try {
        const { data } = await PixChargesAPI.updateReceiver(payload);
        this.receiver = { ...emptyReceiver, ...camelize(data.payload) };
        return this.receiver;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingReceiver: false });
      }
    },

    async fetchWebhookSecret() {
      try {
        const { data } = await PixChargesAPI.getWebhook();
        this.webhookSecret = data.payload?.secret || '';
        this.bacenWebhookUrl = data.payload?.bacen_url || '';
        return this.webhookSecret;
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async rotateWebhookSecret() {
      try {
        const { data } = await PixChargesAPI.rotateWebhook();
        this.webhookSecret = data.payload?.secret || '';
        this.bacenWebhookUrl = data.payload?.bacen_url || '';
        return this.webhookSecret;
      } catch (error) {
        return throwErrorMessage(error);
      }
    },
  },
});
