/* global axios */
import ApiClient from '../ApiClient';

// Variants are nested under their product, so the base resource is `products`
// and every call appends the product id and `variants`.
class CatalogProductVariantsAPI extends ApiClient {
  constructor() {
    super('catalog/products', { accountScoped: true });
  }

  get(productId) {
    return axios.get(`${this.url}/${productId}/variants`);
  }

  create(productId, data) {
    return axios.post(`${this.url}/${productId}/variants`, data);
  }

  update(productId, id, data) {
    return axios.patch(`${this.url}/${productId}/variants/${id}`, data);
  }

  delete(productId, id) {
    return axios.delete(`${this.url}/${productId}/variants/${id}`);
  }
}

export default new CatalogProductVariantsAPI();
