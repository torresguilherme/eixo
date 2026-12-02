import ApiClient from '../ApiClient';

class CatalogCategoriesAPI extends ApiClient {
  constructor() {
    super('catalog/categories', { accountScoped: true });
  }
}

export default new CatalogCategoriesAPI();
