import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CalendarConnectionsAPI from 'dashboard/api/calendar/connections';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelize = data => camelcaseKeys(data || {}, { deep: true });

export const useCalendarConnectionsStore = defineStore('calendarConnections', {
  state: () => ({
    records: [],
    configured: false,
    uiFlags: {
      fetchingList: false,
      deletingItem: false,
      authorizing: false,
    },
  }),

  getters: {
    getConnections: state => state.records,
    isConfigured: state => state.configured,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    async get() {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await CalendarConnectionsAPI.get();
        this.records = camelize(data.payload || []);
        this.configured = Boolean(data.meta?.configured);
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingList: false });
      }
    },

    async authorization() {
      this.setUIFlag({ authorizing: true });
      try {
        const { data } = await CalendarConnectionsAPI.authorization();
        return data.url;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ authorizing: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await CalendarConnectionsAPI.delete(id);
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
