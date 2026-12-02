import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import TrackingLinksAPI from 'dashboard/api/tracking/links';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelizeLink = data => camelcaseKeys(data || {}, { deep: true });

export const useTrackingLinksStore = defineStore('trackingLinks', {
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
    getLinks: state => state.records,
    getLinkById: state => id =>
      state.records.find(link => link.id === Number(id)) || null,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertLink(link) {
      const index = this.records.findIndex(record => record.id === link.id);
      if (index === -1) this.records.push(link);
      else this.records[index] = link;
    },

    async get(params = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await TrackingLinksAPI.get(params);
        this.records = camelizeLink(data.payload || []);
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
        const { data } = await TrackingLinksAPI.create(payload);
        const link = camelizeLink(data.payload);
        this.upsertLink(link);
        return link;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update(id, payload) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await TrackingLinksAPI.update(id, payload);
        const link = camelizeLink(data.payload);
        this.upsertLink(link);
        return link;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await TrackingLinksAPI.delete(id);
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
