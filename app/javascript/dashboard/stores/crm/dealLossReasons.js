import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CrmDealLossReasonsAPI from 'dashboard/api/crm/dealLossReasons';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const byPosition = (a, b) => a.position - b.position || a.id - b.id;

export const useCrmDealLossReasonsStore = defineStore('crmDealLossReasons', {
  state: () => ({
    records: [],
    uiFlags: { fetchingList: false, savingItem: false },
  }),

  getters: {
    getLossReasons: state => state.records,
    getLossReasonById: state => id =>
      state.records.find(reason => reason.id === Number(id)) || null,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    async get() {
      this.uiFlags = { ...this.uiFlags, fetchingList: true };
      try {
        const { data } = await CrmDealLossReasonsAPI.get();
        this.records = camelcaseKeys(data.payload || [], { deep: true });
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.uiFlags = { ...this.uiFlags, fetchingList: false };
      }
    },

    async ensureLoaded() {
      if (this.records.length) return this.records;
      return this.get();
    },

    upsert(reason) {
      const others = this.records.filter(record => record.id !== reason.id);
      this.records = [...others, reason].sort(byPosition);
    },

    async save({ id, name, position }) {
      this.uiFlags = { ...this.uiFlags, savingItem: true };
      try {
        const payload = { deal_loss_reason: { name, position } };
        const { data } = id
          ? await CrmDealLossReasonsAPI.update(id, payload)
          : await CrmDealLossReasonsAPI.create(payload);
        const reason = camelcaseKeys(data.payload, { deep: true });
        this.upsert(reason);
        return reason;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.uiFlags = { ...this.uiFlags, savingItem: false };
      }
    },

    async delete(id) {
      try {
        await CrmDealLossReasonsAPI.delete(id);
        this.records = this.records.filter(record => record.id !== Number(id));
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      }
    },
  },
});
