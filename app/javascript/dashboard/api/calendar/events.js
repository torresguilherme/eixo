/* global axios */
import ApiClient from '../ApiClient';

class CalendarEventsAPI extends ApiClient {
  constructor() {
    super('calendar/events', { accountScoped: true });
  }

  get(params = {}) {
    return axios.get(this.url, { params });
  }

  sync(id) {
    return axios.post(`${this.url}/${id}/sync`);
  }
}

export default new CalendarEventsAPI();
