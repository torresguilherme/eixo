/* global axios */
import ApiClient from './ApiClient';

class ConsultationsAPI extends ApiClient {
  constructor() {
    super('consultations', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new ConsultationsAPI();
