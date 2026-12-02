import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import TrackingJourneysAPI from 'dashboard/api/tracking/journeys';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelizeJourney = data => camelcaseKeys(data || {}, { deep: true });

export const useTrackingJourneysStore = defineStore('trackingJourneys', {
  state: () => ({
    records: [],
    uiFlags: {
      fetchingList: false,
    },
  }),

  getters: {
    getJourneys: state => state.records,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    async get(params = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await TrackingJourneysAPI.get(params);
        this.records = camelizeJourney(data.payload || []);
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingList: false });
      }
    },
  },
});
