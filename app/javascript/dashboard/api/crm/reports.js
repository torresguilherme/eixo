/* global axios */
import ApiClient from '../ApiClient';

class CrmReportsAPI extends ApiClient {
  constructor() {
    super('crm_report', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new CrmReportsAPI();
