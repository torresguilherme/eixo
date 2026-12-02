/* global axios */
import ApiClient from '../ApiClient';

class CalendarConnectionsAPI extends ApiClient {
  constructor() {
    super('calendar/connections', { accountScoped: true });
  }

  get() {
    return axios.get(this.url);
  }

  authorization() {
    return axios.get(`${this.url}/authorization`);
  }
}

export default new CalendarConnectionsAPI();
