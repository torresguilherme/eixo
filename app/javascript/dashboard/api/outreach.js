/* global axios */
import ApiClient from './ApiClient';

// Sending controls of a WhatsApp inbox and the communication preference of a contact.
class OutreachAPI extends ApiClient {
  constructor() {
    super('', { accountScoped: true });
  }

  policyUrl(inboxId) {
    return `${this.baseUrl()}/inboxes/${inboxId}/outreach_policy`;
  }

  preferenceUrl(contactId) {
    return `${this.baseUrl()}/contacts/${contactId}/communication_preference`;
  }

  getPolicy(inboxId, { refresh = false } = {}) {
    return axios.get(this.policyUrl(inboxId), {
      params: refresh ? { refresh: 1 } : {},
    });
  }

  updatePolicy(inboxId, policy) {
    return axios.patch(this.policyUrl(inboxId), { policy });
  }

  pause(inboxId) {
    return axios.post(`${this.policyUrl(inboxId)}/pause`);
  }

  resume(inboxId) {
    return axios.post(`${this.policyUrl(inboxId)}/resume`);
  }

  getPreference(contactId) {
    return axios.get(this.preferenceUrl(contactId));
  }

  updatePreference(contactId, preference) {
    return axios.patch(this.preferenceUrl(contactId), { preference });
  }
}

export default new OutreachAPI();
