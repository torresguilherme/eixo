/* global axios */
import ApiClient from '../ApiClient';

class FinanceCategoriesAPI extends ApiClient {
  constructor() {
    super('finance/categories', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new FinanceCategoriesAPI();
