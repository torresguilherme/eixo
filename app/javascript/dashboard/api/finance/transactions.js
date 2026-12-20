/* global axios */
import ApiClient from '../ApiClient';

class FinanceTransactionsAPI extends ApiClient {
  constructor() {
    super('finance/transactions', { accountScoped: true });
  }

  get(params = {}, { signal } = {}) {
    return axios.get(this.url, { params, signal });
  }

  show(id, { signal } = {}) {
    return axios.get(`${this.url}/${id}`, { signal });
  }

  summary(params = {}) {
    return axios.get(`${this.url}/summary`, { params });
  }

  export(params = {}) {
    return axios.get(`${this.url}/export`, {
      params,
      responseType: 'blob',
    });
  }
}

export default new FinanceTransactionsAPI();
