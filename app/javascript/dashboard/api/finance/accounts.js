/* global axios */
import ApiClient from '../ApiClient';

class FinanceAccountsAPI extends ApiClient {
  constructor() {
    super('finance/accounts', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new FinanceAccountsAPI();
