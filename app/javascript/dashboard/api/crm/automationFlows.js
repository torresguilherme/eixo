/* global axios */
import ApiClient from '../ApiClient';

// Salesbot flows: the ordered, visual automation builder for the CRM space.
class CrmAutomationFlowsAPI extends ApiClient {
  constructor() {
    super('automation_flows', { accountScoped: true });
  }

  // Dry-runs a flow against an optional deal and returns the walk trace. It performs no side
  // effects, so it is safe to call from the builder's test panel.
  simulate(id, dealId) {
    return axios.post(`${this.url}/${id}/simulate`, { deal_id: dealId });
  }
}

export default new CrmAutomationFlowsAPI();
