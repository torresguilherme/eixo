/* global axios */
import ApiClient from './ApiClient';

class AiAgentsAPI extends ApiClient {
  constructor() {
    super('ai_agents', { accountScoped: true });
  }

  preview(agent, messages) {
    return axios.post(`${this.url}/preview`, { ai_agent: agent, messages });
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
