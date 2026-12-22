/* global axios */
import ApiClient from '../ApiClient';

class PixChargesAPI extends ApiClient {
  constructor() {
    super('pix_charges', { accountScoped: true });
  }

  get(params = {}, { signal } = {}) {
    return axios.get(this.url, { params, signal });
  }

  activeForProposal(proposalId) {
    return axios.get(`${this.url}/active_for_proposal`, {
      params: { proposal_id: proposalId, include_balance: true },
    });
  }

  createForProposal(data) {
    return axios.post(`${this.url}/for_proposal`, data);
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
