/* global axios */
import ApiClient from './ApiClient';

class AiAgentsAPI extends ApiClient {
  constructor() {
    super('ai_agents', { accountScoped: true });
  }

  // memory: what the previous test turn returned, so the test conversation
  // remembers like a real one. Nothing is stored for the test.
  preview(agent, messages, memory = null) {
    return axios.post(`${this.url}/preview`, {
      ai_agent: agent,
      messages,
      ...(memory ? { memory } : {}),
    });
  }

  saveApiKey(apiKey) {
    return axios.put(`${this.url}/api_key`, { api_key: apiKey });
  }

  getProvider() {
    return axios.get(`${this.url}/provider`);
  }

  // { provider, api_key?, api_base?, model? }
  saveProvider(settings) {
    return axios.put(`${this.url}/provider`, settings);
  }

  models(settings) {
    return axios.post(`${this.url}/models`, settings);
  }

  // The knowledge base of one agent: files and texts it may quote. Reading a
  // file runs in the background, so create/update return before the source is
  // ready.
  knowledgeSources(agentId) {
    return axios.get(`${this.url}/${agentId}/knowledge_sources`);
  }

  createKnowledgeSource(agentId, { file, ...attributes }) {
    const formData = new FormData();
    Object.entries(attributes).forEach(([key, value]) => {
      if (value !== undefined && value !== null)
        formData.append(`knowledge_source[${key}]`, value);
    });
    if (file) formData.append('file', file);
    return axios.post(`${this.url}/${agentId}/knowledge_sources`, formData);
  }

  updateKnowledgeSource(agentId, sourceId, { file, ...attributes }) {
    const formData = new FormData();
    Object.entries(attributes).forEach(([key, value]) => {
      if (value !== undefined && value !== null)
        formData.append(`knowledge_source[${key}]`, value);
    });
    if (file) formData.append('file', file);
    return axios.patch(
      `${this.url}/${agentId}/knowledge_sources/${sourceId}`,
      formData
    );
  }

  destroyKnowledgeSource(agentId, sourceId) {
    return axios.delete(`${this.url}/${agentId}/knowledge_sources/${sourceId}`);
  }

  reprocessKnowledgeSource(agentId, sourceId) {
    return axios.post(
      `${this.url}/${agentId}/knowledge_sources/${sourceId}/reprocess`
    );
  }
}

export default new AiAgentsAPI();
