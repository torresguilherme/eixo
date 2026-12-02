import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import ProposalDocumentsAPI from 'dashboard/api/proposals/documents';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelizeDocument = data => camelcaseKeys(data || {}, { deep: true });

export const useProposalDocumentsStore = defineStore('proposalDocuments', {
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
    getDocuments: state => state.records,
    getDocumentById: state => id =>
      state.records.find(document => document.id === Number(id)) || null,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertDocument(document) {
      const index = this.records.findIndex(
        record => record.id === document.id
      );
      if (index === -1) this.records.push(document);
      else this.records[index] = document;
    },

    async get(params = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await ProposalDocumentsAPI.get(params);
        this.records = camelizeDocument(data.payload || []);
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
        const { data } = await ProposalDocumentsAPI.create(payload);
        const document = camelizeDocument(data.payload);
        this.upsertDocument(document);
        return document;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update(id, payload) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await ProposalDocumentsAPI.update(id, payload);
        const document = camelizeDocument(data.payload);
        this.upsertDocument(document);
        return document;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await ProposalDocumentsAPI.delete(id);
        this.records = this.records.filter(
          record => record.id !== Number(id)
        );
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingItem: false });
      }
    },
  },
});
