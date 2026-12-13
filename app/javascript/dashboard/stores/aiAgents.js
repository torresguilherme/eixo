import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import snakecaseKeys from 'snakecase-keys';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const toPayload = agent => ({
  ai_agent: snakecaseKeys(
    {
      inboxId: agent.inboxId,
      enabled: agent.enabled,
      name: agent.name,
      schedule: agent.schedule,
      businessDescription: agent.businessDescription,
      instructions: agent.instructions,
      handoffMessage: agent.handoffMessage,
      useCatalog: agent.useCatalog,
    },
    { deep: false }
  ),
});

// The AI agents of the account (one per inbox) and whether the company's
// OpenAI key is set.
export const useAiAgentsStore = defineStore('aiAgents', {
  state: () => ({
    records: [],
    apiKeyConfigured: false,
    hasLoaded: false,
    uiFlags: { fetching: false, saving: false },
  }),

  getters: {
    getAgents: state => state.records,
    getAgentForInbox: state => inboxId =>
      state.records.find(agent => agent.inboxId === Number(inboxId)),
    getActiveAgents: state => state.records.filter(agent => agent.enabled),
  },

  actions: {
    async fetch() {
      this.uiFlags.fetching = true;
      try {
        const { data } = await AiAgentsAPI.get();
        this.records = camelcaseKeys(data.payload || [], { deep: true });
        this.apiKeyConfigured = Boolean(data.meta?.api_key_configured);
        this.hasLoaded = true;
        return this.records;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.uiFlags.fetching = false;
      }
    },

    async save(agent) {
      this.uiFlags.saving = true;
      try {
        const { data } = agent.id
          ? await AiAgentsAPI.update(agent.id, toPayload(agent))
          : await AiAgentsAPI.create(toPayload(agent));
        const saved = camelcaseKeys(data.payload, { deep: true });
        this.records = [
          ...this.records.filter(record => record.id !== saved.id),
          saved,
        ];
        return saved;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.uiFlags.saving = false;
      }
    },

    async saveApiKey(apiKey) {
      try {
        await AiAgentsAPI.saveApiKey(apiKey);
        this.apiKeyConfigured = true;
      } catch (error) {
        throwErrorMessage(error);
      }
    },

    async preview(agent, messages) {
      try {
        const { data } = await AiAgentsAPI.preview(
          toPayload(agent).ai_agent,
          messages
        );
        return camelcaseKeys(data.payload || {});
      } catch (error) {
        return throwErrorMessage(error);
      }
    },
  },
});
