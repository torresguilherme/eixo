import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import TrackingOverviewAPI from 'dashboard/api/tracking/overview';
import { throwErrorMessage } from 'dashboard/store/utils/api';

export const useTrackingOverviewStore = defineStore('trackingOverview', {
  state: () => ({
    summary: null,
    uiFlags: {
      fetching: false,
    },
  }),

  getters: {
    getOverview: state => state.summary,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    async fetch({ days = 30 } = {}) {
      this.setUIFlag({ fetching: true });
      try {
        const { data } = await TrackingOverviewAPI.get({ days });
        this.summary = camelcaseKeys(data || {}, { deep: true });
        return this.summary;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetching: false });
      }
    },
  },
});
