/* global axios */
import ApiClient from '../ApiClient';

class ProposalsAPI extends ApiClient {
  constructor() {
    super('proposals', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new ProposalsAPI();
