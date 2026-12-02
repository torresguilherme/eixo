/* global axios */
import ApiClient from '../ApiClient';

class PixChargesAPI extends ApiClient {
  constructor() {
    super('pix_charges', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }
}

export default new PixChargesAPI();
