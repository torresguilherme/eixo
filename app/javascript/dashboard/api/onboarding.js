/* global axios */
import ApiClient from './ApiClient';

class OnboardingAPI extends ApiClient {
  constructor() {
    super('onboarding', { accountScoped: true });
  }

  update(data) {
    return axios.patch(this.url, data);
  }

  updateSetupGuide(data) {
    return axios.patch(`${this.url}/setup_guide`, data);
  }

  getHelpCenterGeneration() {
    return axios.get(`${this.url}/help_center_generation`);
  }
}

export default new OnboardingAPI();
