import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import ProposalTemplatesAPI from 'dashboard/api/proposals/templates';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelizeTemplate = data => camelcaseKeys(data || {}, { deep: true });

export const useProposalTemplatesStore = defineStore('proposalTemplates', {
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
    getTemplates: state => state.records,
    getTemplateById: state => id =>
      state.records.find(template => template.id === Number(id)) || null,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertTemplate(template) {
      const index = this.records.findIndex(
        record => record.id === template.id
      );
      if (index === -1) this.records.push(template);
      else this.records[index] = template;
    },

    async get(params = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await ProposalTemplatesAPI.get(params);
        this.records = camelizeTemplate(data.payload || []);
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
        const { data } = await ProposalTemplatesAPI.create(payload);
        const template = camelizeTemplate(data.payload);
        this.upsertTemplate(template);
        return template;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update(id, payload) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await ProposalTemplatesAPI.update(id, payload);
        const template = camelizeTemplate(data.payload);
        this.upsertTemplate(template);
        return template;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await ProposalTemplatesAPI.delete(id);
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
