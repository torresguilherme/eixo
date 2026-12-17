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
}

export default new AiAgentsAPI();
