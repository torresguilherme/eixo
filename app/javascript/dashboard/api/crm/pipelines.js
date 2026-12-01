import ApiClient from '../ApiClient';

class CrmPipelinesAPI extends ApiClient {
  constructor() {
    super('pipelines', { accountScoped: true });
  }
}

export default new CrmPipelinesAPI();
