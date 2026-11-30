import ApiClient from '../ApiClient';

class CrmDealLossReasonsAPI extends ApiClient {
  constructor() {
    super('deal_loss_reasons', { accountScoped: true });
  }
}

export default new CrmDealLossReasonsAPI();
