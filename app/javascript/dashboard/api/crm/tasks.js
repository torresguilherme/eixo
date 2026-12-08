/* global axios */
import ApiClient from '../ApiClient';

// Tasks are a nested resource of a deal.
class CrmDealTasksAPI extends ApiClient {
  constructor() {
    super('deals', { accountScoped: true });
  }

  get(dealId) {
    return axios.get(`${this.url}/${dealId}/tasks`);
  }

  create(dealId, data) {
    return axios.post(`${this.url}/${dealId}/tasks`, data);
  }

  update(dealId, id, data) {
    return axios.patch(`${this.url}/${dealId}/tasks/${id}`, data);
  }

  complete(dealId, id) {
    return axios.post(`${this.url}/${dealId}/tasks/${id}/complete`);
  }

  reopen(dealId, id) {
    return axios.post(`${this.url}/${dealId}/tasks/${id}/reopen`);
  }
}

export default new CrmDealTasksAPI();
