/* global axios */
import ApiClient from './ApiClient';

class AiAgentsAPI extends ApiClient {
  constructor() {
    super('ai_agents', { accountScoped: true });
  }

  // memory: what the previous test turn returned, so the test conversation
  // remembers like a real one. Nothing is stored for the test.
  //
  // options.agentId + options.version ('draft') test a saved agent's draft
  // instead of what is typed, which is how the Laboratory tests unpublished
  // changes.
  preview(agent, messages, memory = null, options = {}) {
    return axios.post(`${this.url}/preview`, {
      ai_agent: agent,
      messages,
      ...(memory ? { memory } : {}),
      ...(options.agentId ? { ai_agent_id: options.agentId } : {}),
      ...(options.version ? { version: options.version } : {}),
      ...(options.inboxId ? { inbox_id: options.inboxId } : {}),
    });
  }

  replayTurn(agentId, payload) {
    return axios.post(`${this.url}/${agentId}/lab`, payload);
  }

  runPaidLab(agentId, payload) {
    return axios.post(`${this.url}/${agentId}/lab/paid`, payload);
  }

  usage(params, { signal } = {}) {
    return axios.get(this.url.replace(/ai_agents$/, 'ai_usage'), {
      params,
      signal,
    });
  }

  operation(agentId, { signal } = {}) {
    return axios.get(`${this.url}/${agentId}/operation`, { signal });
  }

  saveBudget(agentId, budget) {
    return axios.patch(this.url.replace(/ai_agents$/, 'ai_usage'), {
      agent_id: agentId,
      budget,
    });
  }

  saveUsagePrice(price) {
    return axios.put(this.url.replace(/ai_agents$/, 'ai_usage/price'), {
      price,
    });
  }

  scenarios(agentId) {
    return axios.get(`${this.url}/${agentId}/scenarios`);
  }

  scenario(agentId, id) {
    return axios.get(`${this.url}/${agentId}/scenarios/${id}`);
  }

  saveScenario(agentId, id, scenario) {
    const url = `${this.url}/${agentId}/scenarios`;
    return id
      ? axios.patch(`${url}/${id}`, { scenario })
      : axios.post(url, { scenario });
  }

  deleteScenario(agentId, id) {
    return axios.delete(`${this.url}/${agentId}/scenarios/${id}`);
  }

  runScenario(agentId, id, versions) {
    return axios.post(`${this.url}/${agentId}/scenarios/${id}/run`, {
      versions,
    });
  }

  scenarioExecution(agentId, id, executionId) {
    return axios.get(`${this.url}/${agentId}/scenarios/${id}/execution`, {
      params: { execution_id: executionId },
    });
  }

  contactMemory({ conversationId, contactId }) {
    return axios.get(this.memoryURL(conversationId, contactId));
  }

  updateContactMemory({ conversationId, contactId }, attributes) {
    return axios.patch(this.memoryURL(conversationId, contactId), attributes);
  }

  memoryURL(conversationId, contactId) {
    const parent = conversationId
      ? `conversations/${conversationId}`
      : `contacts/${contactId}`;
    return this.url.replace(/ai_agents$/, `${parent}/ai_memory`);
  }

  runs(agentId, params) {
    return axios.get(`${this.url}/${agentId}/runs`, { params });
  }

  runDetail(agentId, id) {
    return axios.get(`${this.url}/${agentId}/runs/${id}`);
  }

  reviewRun(agentId, id, review) {
    return axios.put(`${this.url}/${agentId}/runs/${id}/review`, { review });
  }

  gaps(agentId, params) {
    return axios.get(`${this.url}/${agentId}/gaps`, { params });
  }

  gapDetail(agentId, id) {
    return axios.get(`${this.url}/${agentId}/gaps/${id}`);
  }

  draftGap(agentId, id, faq) {
    return axios.patch(`${this.url}/${agentId}/gaps/${id}`, { faq });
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

  updateKnowledgeSource(agentId, sourceId, { file, include, ...attributes }) {
    const formData = new FormData();
    if (include) formData.append('include', true);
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

  // What was actually extracted from a source (passages, or whole rows with
  // their columns) and the disagreements found while reading it.
  knowledgeContent(agentId, sourceId) {
    return axios.get(
      `${this.url}/${agentId}/knowledge_sources/${sourceId}/content`
    );
  }

  knowledgeConflicts(agentId, sourceId) {
    return axios.get(
      `${this.url}/${agentId}/knowledge_sources/${sourceId}/conflicts`
    );
  }

  resolveKnowledgeConflict(agentId, conflictId, status) {
    return axios.patch(
      `${this.url}/${agentId}/knowledge_conflicts/${conflictId}/resolve`,
      { status }
    );
  }

  // The draft: what is being edited and not yet in use. Customers never see it.
  showDraft(agentId) {
    return axios.get(`${this.url}/${agentId}/draft`);
  }

  saveDraft(agentId, changes, revision) {
    return axios.patch(`${this.url}/${agentId}/draft`, {
      draft: changes,
      revision,
    });
  }

  discardDraft(agentId, revision) {
    return axios.delete(`${this.url}/${agentId}/draft`, { data: { revision } });
  }

  publish(agentId, note, revision) {
    return axios.post(`${this.url}/${agentId}/publish`, { note, revision });
  }

  versions(agentId) {
    return axios.get(`${this.url}/${agentId}/versions`);
  }

  showVersion(agentId, versionId) {
    return axios.get(`${this.url}/${agentId}/versions/${versionId}`);
  }

  restoreVersion(agentId, versionId) {
    return axios.post(`${this.url}/${agentId}/versions/${versionId}/restore`);
  }

  createChannel(agentId, attributes) {
    return axios.post(`${this.url}/${agentId}/channels`, {
      channel: attributes,
    });
  }

  updateChannel(agentId, channelId, attributes) {
    return axios.patch(`${this.url}/${agentId}/channels/${channelId}`, {
      channel: attributes,
    });
  }

  destroyChannel(agentId, channelId) {
    return axios.delete(`${this.url}/${agentId}/channels/${channelId}`);
  }

  // Company-wide emergency pause: stops every agent at once, queued answers
  // included.
  getSettings() {
    return axios.get(this.settingsUrl);
  }

  saveMemoryRetention(memoryRetentionDays) {
    return axios.patch(this.settingsUrl, {
      memory_retention_days: memoryRetentionDays,
    });
  }

  setPaused(paused) {
    return axios.put(this.settingsUrl, { paused });
  }

  get settingsUrl() {
    return `${this.baseUrl()}/ai_agent_settings`;
  }
}

export default new AiAgentsAPI();
