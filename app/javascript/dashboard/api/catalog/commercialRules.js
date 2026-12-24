/* global axios */
import ApiClient from '../ApiClient';

class CommercialRulesAPI extends ApiClient {
  constructor() {
    super('catalog/commercial_rules', { accountScoped: true });
  }

  confirm(id, lockVersion) {
    return axios.post(`${this.url}/${id}/confirm`, {
      lock_version: lockVersion,
    });
  }

  disable(id, lockVersion) {
    return axios.post(`${this.url}/${id}/disable`, {
      lock_version: lockVersion,
    });
  }

  reject(id, lockVersion, reason) {
    return axios.post(`${this.url}/${id}/reject`, {
      lock_version: lockVersion,
      reason,
    });
  }

  publish(rules) {
    return axios.post(`${this.url}/publish`, { rules });
  }

  simulate(params) {
    return axios.post(`${this.url}/simulate`, params);
  }

  scan() {
    return axios.post(`${this.url}/scan`);
  }
}

export default new CommercialRulesAPI();
