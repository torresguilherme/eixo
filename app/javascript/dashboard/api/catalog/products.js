/* global axios */
import ApiClient from '../ApiClient';

class CatalogProductsAPI extends ApiClient {
  constructor() {
    super('catalog/products', { accountScoped: true });
  }

  get(params = {}, { signal } = {}) {
    return axios.get(this.url, { params, signal });
  }
}

export default new CatalogProductsAPI();
