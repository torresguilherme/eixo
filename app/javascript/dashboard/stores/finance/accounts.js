import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import FinanceAccountsAPI from 'dashboard/api/finance/accounts';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const camelize = data => camelcaseKeys(data || {}, { deep: true });

export const useFinanceAccountsStore = defineStore('financeAccounts', {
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
    getAccounts: state => state.records,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertAccount(financeAccount) {
      const index = this.records.findIndex(
        record => record.id === financeAccount.id
      );
      if (index === -1) this.records.push(financeAccount);
      else this.records[index] = financeAccount;
    },

    removeAccount(id) {
      this.records = this.records.filter(record => record.id !== Number(id));
    },

    async get(params = {}) {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await FinanceAccountsAPI.get(params);
        this.records = camelize(data.payload || []);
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
        const { data } = await FinanceAccountsAPI.create(payload);
        const financeAccount = camelize(data.payload);
        this.upsertAccount(financeAccount);
        return financeAccount;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update(id, payload) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await FinanceAccountsAPI.update(id, payload);
        const financeAccount = camelize(data.payload);
        this.upsertAccount(financeAccount);
        return financeAccount;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await FinanceAccountsAPI.delete(id);
        this.removeAccount(id);
        return Number(id);
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingItem: false });
      }
    },
  },
});
