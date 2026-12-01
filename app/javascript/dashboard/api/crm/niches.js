/* global axios */
import ApiClient from '../ApiClient';

class CrmNichesAPI extends ApiClient {
  constructor() {
    super('niches', { accountScoped: true });
  }

  // Aplica o preset do nicho escolhido à conta atual.
  apply(key) {
    return axios.post(`${this.url}/apply`, { key });
  }
}

export default new CrmNichesAPI();
