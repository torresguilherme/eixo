/* global axios */
import ApiClient from '../ApiClient';

class CrmDealsAPI extends ApiClient {
  constructor() {
    super('deals', { accountScoped: true });
  }

  get(params = {}, { signal } = {}) {
    return axios.get(this.url, { params, signal });
  }

  show(id, { signal } = {}) {
    return axios.get(`${this.url}/${id}`, { signal });
  }

  summary(params = {}) {
    return axios.get(`${this.url}/summary`, { params });
  }

  reorder(data) {
    return axios.post(`${this.url}/reorder`, data);
  }

  bulkEdit(data) {
    return axios.post(`${this.url}/bulk_edit`, { bulk_edit: data });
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

  timeline(id) {
    return axios.get(`${this.url}/${id}/timeline`);
  }

  aiSummary(id) {
    return axios.post(`${this.url}/${id}/ai_summary`);
  }
}

export default new CrmDealsAPI();
