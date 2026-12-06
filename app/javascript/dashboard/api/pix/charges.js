/* global axios */
import ApiClient from '../ApiClient';

class PixChargesAPI extends ApiClient {
  constructor() {
    super('pix_charges', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }

  // The account-level Pix receiver is readable by every member but only an
  // administrator may change it (or read/rotate the webhook signing secret).
  getReceiver() {
    return axios.get(`${this.url}/receiver`);
  }

  updateReceiver(data) {
    return axios.patch(`${this.url}/receiver`, data);
  }

  getWebhook() {
    return axios.get(`${this.url}/webhook`);
  }

  rotateWebhook() {
    return axios.post(`${this.url}/webhook/rotate`);
  }
}

export default new PixChargesAPI();
