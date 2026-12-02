import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CalendarEventsAPI from 'dashboard/api/calendar/events';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelize = data => camelcaseKeys(data || {}, { deep: true });

const normalizeMeta = meta => ({
  count: Number(meta?.count) || 0,
  currentPage: Number(meta?.current_page) || 1,
});

export const useCalendarEventsStore = defineStore('calendarEvents', {
  state: () => ({
    records: [],
    meta: { count: 0, currentPage: 1 },
    uiFlags: {
      fetchingList: false,
      creatingItem: false,
      updatingItem: false,
      deletingItem: false,
      syncingItem: false,
    },
  }),

  getters: {
    getEvents: state => state.records,
    getMeta: state => state.meta,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertEvent(event) {
      const index = this.records.findIndex(record => record.id === event.id);
      if (index === -1) this.records.push(event);
      else this.records[index] = event;
    },

    removeEvent(id) {
      this.records = this.records.filter(record => record.id !== Number(id));
    },

    async get(params = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await CalendarEventsAPI.get(params);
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
        const { data } = await CalendarEventsAPI.create(payload);
        const event = camelize(data.payload);
        this.upsertEvent(event);
        return event;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update(id, payload) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await CalendarEventsAPI.update(id, payload);
        const event = camelize(data.payload);
        this.upsertEvent(event);
        return event;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await CalendarEventsAPI.delete(id);
        this.removeEvent(id);
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingItem: false });
      }
    },

    async sync(id) {
      this.setUIFlag({ syncingItem: true });
      try {
        const { data } = await CalendarEventsAPI.sync(id);
        const event = camelize(data.payload);
        this.upsertEvent(event);
        return event;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ syncingItem: false });
      }
    },
  },
});
