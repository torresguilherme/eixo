/* global axios */
import ApiClient from '../ApiClient';

class CatalogProductsAPI extends ApiClient {
  constructor() {
    super('catalog/products', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new CatalogProductsAPI();
