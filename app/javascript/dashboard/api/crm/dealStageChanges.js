/* global axios */
import ApiClient from '../ApiClient';

// Stage change history is exposed through a nested resource of the deal.
class CrmDealStageChangesAPI extends ApiClient {
  constructor() {
    super('deals', { accountScoped: true });
  }

  get(dealId) {
    return axios.get(`${this.url}/${dealId}/deal_stage_changes`);
  }
}

export default new CrmDealStageChangesAPI();
