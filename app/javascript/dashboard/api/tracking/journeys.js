/* global axios */
import ApiClient from '../ApiClient';

class TrackingJourneysAPI extends ApiClient {
  constructor() {
    super('tracking/journeys', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new TrackingJourneysAPI();
