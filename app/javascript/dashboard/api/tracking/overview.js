/* global axios */
import ApiClient from '../ApiClient';

class TrackingOverviewAPI extends ApiClient {
  constructor() {
    super('tracking/overview', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new TrackingOverviewAPI();
