/* global axios */
import ApiClient from '../ApiClient';

class ProposalsAPI extends ApiClient {
  constructor() {
    super('proposals', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }

  sendEmail(id, data) {
    return axios.post(`${this.url}/${id}/email`, data);
  }

  export(params = {}) {
    return axios.get(`${this.url}/export`, {
      params,
      responseType: 'blob',
    });
  }
}

export default new ProposalsAPI();
