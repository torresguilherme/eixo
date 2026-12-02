/* global axios */
import ApiClient from '../ApiClient';

class TrackingAttributionAPI extends ApiClient {
  constructor() {
    super('tracking/attribution', { accountScoped: true });
  }

  create(data) {
    return axios.post(this.url, data);
  }
}

export default new TrackingAttributionAPI();
