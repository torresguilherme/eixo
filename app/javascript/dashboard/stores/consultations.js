import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import ConsultationsAPI from 'dashboard/api/consultations';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelize = data => camelcaseKeys(data || {}, { deep: true });

const normalizeMeta = meta => ({
  count: Number(meta?.count) || 0,
  currentPage: Number(meta?.current_page) || 1,
});

export const useConsultationsStore = defineStore('consultations', {
  state: () => ({
    records: [],
    meta: { count: 0, currentPage: 1 },
    uiFlags: {
      fetchingList: false,
      creatingItem: false,
      updatingItem: false,
      deletingItem: false,
    },
  }),

  getters: {
    getConsultations: state => state.records,
    getMeta: state => state.meta,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertConsultation(consultation) {
      const index = this.records.findIndex(
        record => record.id === consultation.id
      );
      if (index === -1) this.records.push(consultation);
      else this.records[index] = consultation;
    },

    removeConsultation(id) {
      this.records = this.records.filter(record => record.id !== Number(id));
    },

    async get(params = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await ConsultationsAPI.get(params);
        this.records = camelize(data.payload || []);
        this.meta = normalizeMeta(data.meta);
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
        const { data } = await ConsultationsAPI.create(payload);
        const consultation = camelize(data.payload);
        this.upsertConsultation(consultation);
        return consultation;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update(id, payload) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await ConsultationsAPI.update(id, payload);
        const consultation = camelize(data.payload);
        this.upsertConsultation(consultation);
        return consultation;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await ConsultationsAPI.delete(id);
        this.removeConsultation(id);
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingItem: false });
      }
    },
  },
});
