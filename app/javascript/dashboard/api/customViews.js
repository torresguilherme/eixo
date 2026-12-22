/* global axios */
import ApiClient from './ApiClient';

class CustomViewsAPI extends ApiClient {
  constructor() {
    super('custom_filters', { accountScoped: true });
  }

  getCustomViewsByFilterType(type, signal) {
    const url = `${this.url}?filter_type=${type}`;
    return signal ? axios.get(url, { signal }) : axios.get(url);
  }

  deleteCustomViews(id, type, lockVersion) {
    const url = `${this.url}/${id}?filter_type=${type}`;
    if (lockVersion === undefined) return axios.delete(url);

    return axios.delete(url, { params: { lock_version: lockVersion } });
  }
}

export default new CustomViewsAPI();
