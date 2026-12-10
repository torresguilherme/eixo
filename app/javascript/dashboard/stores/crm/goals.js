import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import CrmGoalsAPI from 'dashboard/api/crm/goals';
import { throwErrorMessage } from 'dashboard/store/utils/api';

export const useCrmGoalsStore = defineStore('crmGoals', {
  state: () => ({
    records: [],
    uiFlags: { fetchingList: false, savingItem: false },
  }),

  getters: {
    getGoals: state => state.records,
    getTeamGoal: state => state.records.find(goal => !goal.userId) || null,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    async get(month) {
      this.uiFlags = { ...this.uiFlags, fetchingList: true };
      try {
        const { data } = await CrmGoalsAPI.get({ month });
        this.records = camelcaseKeys(data.payload || [], { deep: true });
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.uiFlags = { ...this.uiFlags, fetchingList: false };
      }
    },

    async save({ id, userId, periodStart, targetValue, targetWonCount }) {
      this.uiFlags = { ...this.uiFlags, savingItem: true };
      try {
        const payload = {
          crm_goal: {
            user_id: userId || null,
            period_start: periodStart,
            target_value: targetValue,
            target_won_count: targetWonCount,
          },
        };
        const { data } = id
          ? await CrmGoalsAPI.update(id, payload)
          : await CrmGoalsAPI.create(payload);
        const goal = camelcaseKeys(data.payload, { deep: true });
        this.records = [
          ...this.records.filter(record => record.id !== goal.id),
          goal,
        ];
        return goal;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.uiFlags = { ...this.uiFlags, savingItem: false };
      }
    },

    async delete(id) {
      try {
        await CrmGoalsAPI.delete(id);
        this.records = this.records.filter(record => record.id !== Number(id));
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      }
    },
  },
});
