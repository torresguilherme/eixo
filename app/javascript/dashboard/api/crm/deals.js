/* global axios */
import ApiClient from '../ApiClient';

class CrmDealsAPI extends ApiClient {
  constructor() {
    super('deals', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }

  // Aggregated dashboard metrics, computed on the backend.
  metrics(params = {}) {
    return axios.get(`${this.url}/metrics`, { params });
  }

  move(id, data) {
    return axios.post(`${this.url}/${id}/move`, data);
  }

  close(id, data) {
    return axios.post(`${this.url}/${id}/close`, data);
  }

  reopen(id, data) {
    return axios.post(`${this.url}/${id}/reopen`, data);
  }

  // On-demand AI field suggestions for a deal; the response is not persisted.
  suggest(id) {
    return axios.post(`${this.url}/${id}/suggest`);
  }
}

export default new CrmDealsAPI();
