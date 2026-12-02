import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import TrackingCampaignsAPI from 'dashboard/api/tracking/campaigns';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelizeCampaign = data => camelcaseKeys(data || {}, { deep: true });

export const useTrackingCampaignsStore = defineStore('trackingCampaigns', {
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
    getCampaigns: state => state.records,
    getCampaignById: state => id =>
      state.records.find(campaign => campaign.id === Number(id)) || null,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertCampaign(campaign) {
      const index = this.records.findIndex(record => record.id === campaign.id);
      if (index === -1) this.records.push(campaign);
      else this.records[index] = campaign;
    },

    async get(params = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await TrackingCampaignsAPI.get(params);
        this.records = camelizeCampaign(data.payload || []);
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
        const { data } = await TrackingCampaignsAPI.create(payload);
        const campaign = camelizeCampaign(data.payload);
        this.upsertCampaign(campaign);
        return campaign;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update(id, payload) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await TrackingCampaignsAPI.update(id, payload);
        const campaign = camelizeCampaign(data.payload);
        this.upsertCampaign(campaign);
        return campaign;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await TrackingCampaignsAPI.delete(id);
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
