import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import ProposalsAPI from 'dashboard/api/proposals/proposals';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelizeProposal = data => camelcaseKeys(data || {}, { deep: true });

const normalizeMeta = meta => ({
  count: Number(meta?.count) || 0,
  currentPage: Number(meta?.current_page) || 1,
});

export const useProposalsStore = defineStore('proposals', {
  state: () => ({
    records: [],
    meta: { count: 0, currentPage: 1 },
    uiFlags: {
      fetchingList: false,
      fetchingItem: false,
      creatingItem: false,
      updatingItem: false,
      deletingItem: false,
      sendingEmail: false,
      exporting: false,
    },
  }),

  getters: {
    getProposals: state => state.records,
    getProposalById: state => id =>
      state.records.find(proposal => proposal.id === Number(id)) || null,
    getMeta: state => state.meta,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertProposal(proposal) {
      const index = this.records.findIndex(record => record.id === proposal.id);
      if (index === -1) this.records.push(proposal);
      else this.records[index] = proposal;
    },

    removeProposal(id) {
      this.records = this.records.filter(record => record.id !== Number(id));
    },

    async get(params = {}, { signal } = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await ProposalsAPI.get(params, { signal });
        signal?.throwIfAborted();
        this.records = camelizeProposal(data.payload || []);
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
        const { data } = await ProposalsAPI.show(id);
        const proposal = camelizeProposal(data.payload);
        this.upsertProposal(proposal);
        return proposal;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingItem: false });
      }
    },

    async create(payload) {
      this.setUIFlag({ creatingItem: true });
      try {
        const { data } = await ProposalsAPI.create(payload);
        const proposal = camelizeProposal(data.payload);
        this.upsertProposal(proposal);
        return proposal;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update(id, payload) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await ProposalsAPI.update(id, payload);
        const proposal = camelizeProposal(data.payload);
        this.upsertProposal(proposal);
        return proposal;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async updateStatus(id, status) {
      return this.update(id, { proposal: { status } });
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await ProposalsAPI.delete(id);
        this.removeProposal(id);
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingItem: false });
      }
    },

    async sendEmail(id, payload) {
      this.setUIFlag({ sendingEmail: true });
      try {
        await ProposalsAPI.sendEmail(id, payload);
        return true;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ sendingEmail: false });
      }
    },

    async exportCsv(params = {}) {
      this.setUIFlag({ exporting: true });
      try {
        const { data } = await ProposalsAPI.export(params);
        return data;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ exporting: false });
      }
    },
  },
});
