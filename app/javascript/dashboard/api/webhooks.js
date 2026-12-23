/* global axios */
import ApiClient from './ApiClient';

class WebHooks extends ApiClient {
  constructor() {
    super('webhooks', { accountScoped: true });
  }

  test(id) {
    return axios.post(`${this.url}/${id}/test`);
  }
}

export default new WebHooks();
