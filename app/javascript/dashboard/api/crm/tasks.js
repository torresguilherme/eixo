/* global axios */
import ApiClient from '../ApiClient';

class CrmTasksAPI extends ApiClient {
  constructor() {
    super('crm_tasks', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new CrmTasksAPI();
