/* global axios */
import ApiClient from '../ApiClient';

class FinanceTransactionsAPI extends ApiClient {
  constructor() {
    super('finance/transactions', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }

  summary(params = {}) {
    return axios.get(`${this.url}/summary`, { params });
  }
}

export default new FinanceTransactionsAPI();
