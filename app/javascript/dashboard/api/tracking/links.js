/* global axios */
import ApiClient from '../ApiClient';

class TrackingLinksAPI extends ApiClient {
  constructor() {
    super('tracking/links', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new TrackingLinksAPI();
