/* global axios */
import ApiClient from '../ApiClient';

class PixReceiptsAPI extends ApiClient {
  constructor() {
    super('finance/pix_receipts', { accountScoped: true });
  }

  get(beforeId, { signal } = {}) {
    return axios.get(this.url, { params: { before_id: beforeId }, signal });
  }

  reconcile(id) {
    return axios.post(`${this.url}/${id}/reconcile`);
  }

  summary({ signal } = {}) {
    return axios.get(`${this.url}/summary`, { signal });
  }
}

export default new PixReceiptsAPI();
