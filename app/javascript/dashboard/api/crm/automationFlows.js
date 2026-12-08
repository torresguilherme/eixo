import ApiClient from '../ApiClient';

// Salesbot flows: the ordered, visual automation builder for the CRM space.
class CrmAutomationFlowsAPI extends ApiClient {
  constructor() {
    super('automation_flows', { accountScoped: true });
  }
}

export default new CrmAutomationFlowsAPI();
