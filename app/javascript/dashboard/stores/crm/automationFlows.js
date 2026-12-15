import { defineStore } from 'pinia';
import CrmAutomationFlowsAPI from 'dashboard/api/crm/automationFlows';
import {
  buildFlowCreateParams,
  buildFlowUpdateParams,
  normalizeFlow,
} from 'dashboard/helper/crm/automationFlowPayload';
import { throwErrorMessage } from 'dashboard/store/utils/api';

export const useCrmAutomationFlowsStore = defineStore('crmAutomationFlows', {
  state: () => ({
    records: [],
    uiFlags: {
      fetchingList: false,
      fetchingItem: false,
      creatingItem: false,
      updatingItem: false,
      deletingItem: false,
      togglingItem: false,
    },
  }),

  getters: {
    getFlows: state => state.records,
    getFlowById: state => id =>
      state.records.find(flow => flow.id === Number(id)) || null,
    getUIFlags: state => state.uiFlags,
  },

  actions: {
    setUIFlag(flags) {
      this.uiFlags = { ...this.uiFlags, ...flags };
    },

    upsertFlow(flow) {
      const index = this.records.findIndex(record => record.id === flow.id);
      if (index === -1) this.records.push(flow);
      else this.records[index] = flow;
    },

    removeFlow(id) {
      this.records = this.records.filter(record => record.id !== Number(id));
    },

    async get() {
      this.setUIFlag({ fetchingList: true });
      try {
        const { data } = await CrmAutomationFlowsAPI.get();
        this.records = (data.payload || []).map(normalizeFlow);
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ fetchingList: false });
      }
    },

    async create(flow) {
      this.setUIFlag({ creatingItem: true });
      try {
        const { data } = await CrmAutomationFlowsAPI.create(
          buildFlowCreateParams(flow)
        );
        const created = normalizeFlow(data.payload);
        this.upsertFlow(created);
        return created;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ creatingItem: false });
      }
    },

    async update(id, flow) {
      this.setUIFlag({ updatingItem: true });
      try {
        const { data } = await CrmAutomationFlowsAPI.update(
          id,
          buildFlowUpdateParams(flow)
        );
        const updated = normalizeFlow(data.payload);
        this.upsertFlow(updated);
        return updated;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ updatingItem: false });
      }
    },

    // Toggle flips the active flag through the same update endpoint, without
    // touching the steps.
    async toggle(flow) {
      this.setUIFlag({ togglingItem: true });
      try {
        const { data } = await CrmAutomationFlowsAPI.update(flow.id, {
          automation_flow: { active: !flow.active },
        });
        const updated = normalizeFlow(data.payload);
        this.upsertFlow(updated);
        return updated;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ togglingItem: false });
      }
    },

    async delete(id) {
      this.setUIFlag({ deletingItem: true });
      try {
        await CrmAutomationFlowsAPI.delete(id);
        this.removeFlow(id);
        return true;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.setUIFlag({ deletingItem: false });
      }
    },

    // Dry-runs the flow and returns the walk trace. It is read-only on the server, so it has
    // no UI flag of its own; the test panel tracks its own loading state.
    async simulate(id, dealId) {
      try {
        const { data } = await CrmAutomationFlowsAPI.simulate(id, dealId);
        return data;
      } catch (error) {
        return throwErrorMessage(error);
      }
    },
  },
});
