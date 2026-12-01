import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CrmDealLossReasonsAPI from 'dashboard/api/crm/dealLossReasons';
import { throwErrorMessage } from 'dashboard/store/utils/api';

export const useCrmDealLossReasonsStore = defineStore('crmDealLossReasons', {
  state: () => ({
    records: [],
    uiFlags: { fetchingList: false },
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
  },
});
