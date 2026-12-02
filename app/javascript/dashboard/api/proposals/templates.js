/* global axios */
import ApiClient from '../ApiClient';

class ProposalTemplatesAPI extends ApiClient {
  constructor() {
    super('proposals/templates', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new ProposalTemplatesAPI();
