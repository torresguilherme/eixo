import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CrmTasksAPI from 'dashboard/api/crm/tasks';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const toPayload = task => {
  const payload = {};
  const fields = {
    title: 'title',
    description: 'description',
    dueAt: 'due_at',
    dealId: 'deal_id',
    contactId: 'contact_id',
    conversationId: 'conversation_id',
    assigneeId: 'assignee_id',
    completed: 'completed',
  };
  Object.entries(fields).forEach(([key, apiKey]) => {
    if (task[key] !== undefined) payload[apiKey] = task[key];
  });
  return { crm_task: payload };
};

// Keeps open tasks first by due date, then completed ones, matching the API.
const byDue = (a, b) =>
  Number(Boolean(a.completedAt)) - Number(Boolean(b.completedAt)) ||
  a.dueAt - b.dueAt ||
  a.id - b.id;

export const useCrmTasksStore = defineStore('crmTasks', {
  state: () => ({
    records: [],
    meta: { count: 0, mineOverdue: 0, mineDueToday: 0 },
    uiFlags: { fetchingList: false, savingItem: false },
  }),

  getters: {
    getTasks: state => state.records,
    getMeta: state => state.meta,
    getUIFlags: state => state.uiFlags,
    // Tasks needing attention today: overdue or due later today.
    getAttentionCount: state =>
      (state.meta.mineOverdue || 0) + (state.meta.mineDueToday || 0),
  },

  actions: {
    async get(params = {}) {
      this.uiFlags = { ...this.uiFlags, fetchingList: true };
      try {
        const { data } = await CrmTasksAPI.get(params);
        this.records = camelcaseKeys(data.payload || [], { deep: true });
        this.meta = camelcaseKeys(data.meta || {}, { deep: true });
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.uiFlags = { ...this.uiFlags, fetchingList: false };
      }
    },

    // Refreshes only the counters behind the sidebar badge.
    async refreshCounts() {
      try {
        const { data } = await CrmTasksAPI.get({ mine: true });
        this.meta = camelcaseKeys(data.meta || {}, { deep: true });
      } catch {
        // The badge is a hint; a failed refresh keeps the last known counts.
      }
      return this.meta;
    },

    upsert(task) {
      const others = this.records.filter(record => record.id !== task.id);
      this.records = [...others, task].sort(byDue);
    },

    async save(task) {
      this.uiFlags = { ...this.uiFlags, savingItem: true };
      try {
        const { data } = task.id
          ? await CrmTasksAPI.update(task.id, toPayload(task))
          : await CrmTasksAPI.create(toPayload(task));
        const saved = camelcaseKeys(data.payload, { deep: true });
        this.upsert(saved);
        this.refreshCounts();
        return saved;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.uiFlags = { ...this.uiFlags, savingItem: false };
      }
    },

    async setCompleted(id, completed) {
      return this.save({ id, completed });
    },

    async delete(id) {
      try {
        await CrmTasksAPI.delete(id);
        this.records = this.records.filter(record => record.id !== Number(id));
        this.refreshCounts();
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      }
    },
  },
});
