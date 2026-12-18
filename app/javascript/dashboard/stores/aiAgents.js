import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import snakecaseKeys from 'snakecase-keys';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import { throwErrorMessage } from 'dashboard/store/utils/api';

const toPayload = agent => ({
  ai_agent: {
    ...snakecaseKeys(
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
    settings: snakecaseKeys(agent.settings || {}, { deep: true }),
  },
});

// The AI agents of the account (one per inbox) and the company's AI provider
// (which AI, model and whether a key is set; the key itself never comes back).
export const useAiAgentsStore = defineStore('aiAgents', {
  state: () => ({
    records: [],
    apiKeyConfigured: false,
    provider: { configured: false, providers: [] },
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
        if (data.meta?.provider) {
          this.provider = camelcaseKeys(data.meta.provider, { deep: true });
        }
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

    async saveProvider(settings) {
      try {
        const { data } = await AiAgentsAPI.saveProvider(settings);
        this.provider = camelcaseKeys(data, { deep: true });
        this.apiKeyConfigured = true;
        return this.provider;
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async listModels(settings) {
      try {
        const { data } = await AiAgentsAPI.models(settings);
        return { status: data.status, models: data.models || [] };
      } catch {
        return { status: 'unavailable', models: [] };
      }
    },

    async preview(agent, messages, memory = null) {
      try {
        const { data } = await AiAgentsAPI.preview(
          toPayload(agent).ai_agent,
          messages,
          memory
        );
        // The memory goes back to the server as it came: keep its keys.
        const { memory: nextMemory = null, ...payload } = data.payload || {};
        return {
          ...camelcaseKeys(payload, { deep: true }),
          memory: nextMemory,
        };
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async fetchKnowledgeSources(agentId) {
      try {
        const { data } = await AiAgentsAPI.knowledgeSources(agentId);
        return {
          sources: camelcaseKeys(data.payload || [], { deep: true }),
          meta: camelcaseKeys(data.meta || {}, { deep: true }),
        };
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async createKnowledgeSource(agentId, attributes) {
      try {
        const { data } = await AiAgentsAPI.createKnowledgeSource(
          agentId,
          attributes
        );
        return camelcaseKeys(data.payload, { deep: true });
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async updateKnowledgeSource(agentId, sourceId, attributes) {
      try {
        const { data } = await AiAgentsAPI.updateKnowledgeSource(
          agentId,
          sourceId,
          attributes
        );
        return camelcaseKeys(data.payload, { deep: true });
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async destroyKnowledgeSource(agentId, sourceId) {
      try {
        await AiAgentsAPI.destroyKnowledgeSource(agentId, sourceId);
        return true;
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async reprocessKnowledgeSource(agentId, sourceId) {
      try {
        const { data } = await AiAgentsAPI.reprocessKnowledgeSource(
          agentId,
          sourceId
        );
        return camelcaseKeys(data.payload, { deep: true });
      } catch (error) {
        return throwErrorMessage(error);
      }
    },
  },
});
