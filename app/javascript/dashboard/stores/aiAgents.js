import { defineStore } from 'pinia';
import camelcaseKeys from 'camelcase-keys';
import snakecaseKeys from 'snakecase-keys';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import { throwErrorMessage } from 'dashboard/store/utils/api';
import { isWorking } from 'dashboard/routes/dashboard/settings/aiAgent/agentReadiness';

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
    ...(agent.settings && {
      settings: snakecaseKeys(agent.settings, { deep: true }),
    }),
  },
  // Top-level on purpose: `draft: true` asks create to leave the agent's first
  // version as a draft (the central's onboarding), instead of published.
  ...(agent.draft ? { draft: true } : {}),
});

// The AI agents of the account (one per inbox) and the company's AI provider
// (which AI, model and whether a key is set; the key itself never comes back).
export const useAiAgentsStore = defineStore('aiAgents', {
  state: () => ({
    records: [],
    apiKeyConfigured: false,
    provider: { configured: false, providers: [] },
    settings: { paused: false, pausedAt: null, pausedBy: null },
    hasLoaded: false,
    uiFlags: { fetching: false, saving: false },
  }),

  getters: {
    getAgents: state => state.records,
    getAgentForInbox: state => inboxId =>
      state.records.find(agent => agent.inboxId === Number(inboxId)),
    getActiveAgents: state => state.records.filter(agent => agent.enabled),
    // Turned on is not enough: a pause, a limit or a missing key stops an agent.
    getWorkingAgents: state => state.records.filter(isWorking),
  },

  actions: {
    async fetch() {
      this.uiFlags.fetching = true;
      try {
        const { data } = await AiAgentsAPI.get();
        this.records = camelcaseKeys(data.payload || [], { deep: true });
        this.apiKeyConfigured = Boolean(data.meta?.api_key_configured);
        if (data.meta?.paused !== undefined) {
          this.settings = {
            ...this.settings,
            paused: Boolean(data.meta.paused),
          };
        }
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

    // After a pause, a new key or a channel change, asks the server again whether each
    // agent can answer. A failure keeps the last known state; the screen has a refresh.
    async refreshReadiness() {
      try {
        const { data } = await AiAgentsAPI.get();
        const fresh = new Map(
          camelcaseKeys(data.payload || [], { deep: true }).map(agent => [
            agent.id,
            agent.readiness,
          ])
        );
        this.records = this.records.map(agent => ({
          ...agent,
          readiness: fresh.get(agent.id) || agent.readiness,
        }));
      } catch {
        // Nothing to undo: the change itself was already saved.
      }
    },

    async save(agent) {
      this.uiFlags.saving = true;
      try {
        const { data } = agent.id
          ? await AiAgentsAPI.update(agent.id, toPayload(agent))
          : await AiAgentsAPI.create(toPayload(agent));
        const saved = camelcaseKeys(data.payload, { deep: true });
        this.replaceRecord(saved);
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
        this.refreshReadiness();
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

    async preview(agent, messages, memory = null, options = {}) {
      try {
        const { data } = await AiAgentsAPI.preview(
          toPayload(agent).ai_agent,
          messages,
          memory,
          options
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

    async replayTurn(agentId, payload) {
      try {
        const { data } = await AiAgentsAPI.replayTurn(agentId, payload);
        const { memory, ...result } = data.payload;
        return { ...camelcaseKeys(result, { deep: true }), memory };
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

    async fetchKnowledgeContent(agentId, sourceId) {
      try {
        const { data } = await AiAgentsAPI.knowledgeContent(agentId, sourceId);
        return {
          chunks: camelcaseKeys(data.payload?.chunks || [], { deep: true }),
          total: data.payload?.total || 0,
        };
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async fetchKnowledgeConflicts(agentId, sourceId) {
      try {
        const { data } = await AiAgentsAPI.knowledgeConflicts(
          agentId,
          sourceId
        );
        return camelcaseKeys(data.payload || [], { deep: true });
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async resolveKnowledgeConflict(agentId, conflictId, status) {
      try {
        await AiAgentsAPI.resolveKnowledgeConflict(agentId, conflictId, status);
        return true;
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async fetchDraft(agentId) {
      try {
        const { data } = await AiAgentsAPI.showDraft(agentId);
        return {
          draft: data.payload
            ? camelcaseKeys(data.payload, { deep: true })
            : null,
          publishedNumber: data.meta?.published_number,
          metaRevision: data.meta?.revision,
        };
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async saveDraft(agentId, changes, revision) {
      try {
        const { data } = await AiAgentsAPI.saveDraft(
          agentId,
          snakecaseKeys(changes, { deep: true }),
          revision
        );
        return {
          draft: data.payload
            ? camelcaseKeys(data.payload, { deep: true })
            : null,
          publishedNumber: data.meta?.published_number,
          metaRevision: data.meta?.revision,
        };
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async discardDraft(agentId, revision) {
      try {
        await AiAgentsAPI.discardDraft(agentId, revision);
        return true;
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async publish(agentId, note, revision) {
      try {
        const { data } = await AiAgentsAPI.publish(agentId, note, revision);
        const saved = camelcaseKeys(data.payload, { deep: true });
        this.replaceRecord(saved);
        return saved;
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async fetchVersions(agentId) {
      try {
        const { data } = await AiAgentsAPI.versions(agentId);
        return camelcaseKeys(data.payload || [], { deep: true });
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async fetchVersion(agentId, versionId) {
      try {
        const { data } = await AiAgentsAPI.showVersion(agentId, versionId);
        return camelcaseKeys(data.payload, { deep: true });
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async restoreVersion(agentId, versionId) {
      try {
        const { data } = await AiAgentsAPI.restoreVersion(agentId, versionId);
        return {
          draft: data.payload
            ? camelcaseKeys(data.payload, { deep: true })
            : null,
          publishedNumber: data.meta?.published_number,
          metaRevision: data.meta?.revision,
        };
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async createChannel(agentId, attributes) {
      try {
        const { data } = await AiAgentsAPI.createChannel(agentId, attributes);
        const channel = camelcaseKeys(data.payload, { deep: true });
        this.addChannel(agentId, channel);
        this.refreshReadiness();
        return channel;
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async updateChannel(agentId, channelId, attributes) {
      try {
        const { data } = await AiAgentsAPI.updateChannel(
          agentId,
          channelId,
          attributes
        );
        const channel = camelcaseKeys(data.payload, { deep: true });
        this.addChannel(agentId, channel);
        this.refreshReadiness();
        return channel;
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async destroyChannel(agentId, channelId) {
      try {
        await AiAgentsAPI.destroyChannel(agentId, channelId);
        this.records = this.records.map(agent =>
          agent.id === agentId
            ? {
                ...agent,
                channels: (agent.channels || []).filter(
                  channel => channel.id !== channelId
                ),
              }
            : agent
        );
        this.refreshReadiness();
        return true;
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async fetchSettings() {
      try {
        const { data } = await AiAgentsAPI.getSettings();
        this.settings = camelcaseKeys(data.payload, { deep: true });
        return this.settings;
      } catch (error) {
        return throwErrorMessage(error);
      }
    },

    async setPaused(paused) {
      this.uiFlags.saving = true;
      try {
        const { data } = await AiAgentsAPI.setPaused(paused);
        this.settings = camelcaseKeys(data.payload, { deep: true });
        await this.refreshReadiness();
        return this.settings;
      } catch (error) {
        return throwErrorMessage(error);
      } finally {
        this.uiFlags.saving = false;
      }
    },

    replaceRecord(agent) {
      const known = this.records.some(record => record.id === agent.id);
      this.records = known
        ? this.records.map(record => (record.id === agent.id ? agent : record))
        : [...this.records, agent];
    },

    addChannel(agentId, channel) {
      this.records = this.records.map(agent => {
        if (agent.id !== agentId) return agent;
        const channels = (agent.channels || []).filter(
          item => item.id !== channel.id
        );
        return { ...agent, channels: [...channels, channel] };
      });
    },
  },
});
