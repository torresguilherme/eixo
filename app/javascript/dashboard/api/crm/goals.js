/* global axios */
import ApiClient from '../ApiClient';

class CrmGoalsAPI extends ApiClient {
  constructor() {
    super('crm_goals', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new CrmGoalsAPI();
