/* global axios */
import ApiClient from '../ApiClient';

class TrackingCampaignsAPI extends ApiClient {
  constructor() {
    super('tracking/campaigns', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new TrackingCampaignsAPI();
