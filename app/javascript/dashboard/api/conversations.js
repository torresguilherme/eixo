/* global axios */
import ApiClient from './ApiClient';

class ConversationApi extends ApiClient {
  constructor() {
    super('conversations', { accountScoped: true });
  }

  getLabels(conversationID) {
    return axios.get(`${this.url}/${conversationID}/labels`);
  }

  getCommercialRefs(conversationId, { signal } = {}) {
    return axios.get(`${this.url}/${conversationId}/commercial_refs`, {
      signal,
    });
  }

  getCampaignHistory(conversationId, { before, signal } = {}) {
    return axios.get(`${this.url}/${conversationId}/campaign_history`, {
      params: { before },
      signal,
    });
  }

  updateLabels(conversationID, labels) {
    return axios.post(`${this.url}/${conversationID}/labels`, { labels });
  }

  getSuggestions(conversationID, type) {
    return axios.get(`${this.url}/${conversationID}/suggestions/${type}`);
  }

  getAiAttendance(conversationId, { signal } = {}) {
    return axios.get(`${this.url}/${conversationId}/ai_attendance`, { signal });
  }

  setAiAttendance(conversationId, state) {
    return axios.put(`${this.url}/${conversationId}/ai_attendance`, { state });
  }

  getAgentSuggestion(conversationId, { signal } = {}) {
    return axios.get(`${this.url}/${conversationId}/ai_reply_suggestions`, {
      signal,
    });
  }

  requestAgentSuggestion(conversationId, previousId) {
    return axios.post(`${this.url}/${conversationId}/ai_reply_suggestions`, {
      previous_id: previousId,
    });
  }

  reviewAgentSuggestion(conversationId, id, action, content) {
    return axios.post(
      `${this.url}/${conversationId}/ai_reply_suggestions/${id}/${action}`,
      { suggestion_content: content }
    );
  }

  getUnreadCounts() {
    return axios.get(`${this.url}/unread_counts`);
  }
}

export default new ConversationApi();
