import ApiClient from '../ApiClient';

class CatalogSuppliersAPI extends ApiClient {
  constructor() {
    super('catalog/suppliers', { accountScoped: true });
  }
}

export default new CatalogSuppliersAPI();
