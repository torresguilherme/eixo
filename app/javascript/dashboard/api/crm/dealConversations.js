/* global axios */
import ApiClient from '../ApiClient';

// Conversations are associated to a deal through the nested resource.
class CrmDealConversationsAPI extends ApiClient {
  constructor() {
    super('deals', { accountScoped: true });
  }

  get(dealId) {
    return axios.get(`${this.url}/${dealId}/deal_conversations`);
  }

  create(dealId, data) {
    return axios.post(`${this.url}/${dealId}/deal_conversations`, data);
  }

  delete(dealId, id) {
    return axios.delete(`${this.url}/${dealId}/deal_conversations/${id}`);
  }
}

export default new CrmDealConversationsAPI();
