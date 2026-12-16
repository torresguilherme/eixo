/* global axios */
import ApiClient from '../ApiClient';

class CrmTasksAPI extends ApiClient {
  constructor() {
    super('crm_tasks', { accountScoped: true });
  }

  get(params = {}, { signal } = {}) {
    return axios.get(this.url, { params, signal });
  }
}

export default new CrmTasksAPI();
