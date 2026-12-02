/* global axios */
import ApiClient from '../ApiClient';

// Stock movements are nested under their product and read-only aside from
// creation.
class CatalogStockMovementsAPI extends ApiClient {
  constructor() {
    super('catalog/products', { accountScoped: true });
  }

  get(productId) {
    return axios.get(`${this.url}/${productId}/stock_movements`);
  }

  create(productId, data) {
    return axios.post(`${this.url}/${productId}/stock_movements`, data);
  }
}

export default new CatalogStockMovementsAPI();
