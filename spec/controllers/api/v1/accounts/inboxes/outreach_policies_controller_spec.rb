require 'rails_helper'

RSpec.describe 'WhatsApp controls API', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:channel) do
    create(:channel_whatsapp, account: account, provider: 'evolution', phone_number: '+5511900000003', sync_templates: false,
                              validate_provider_config: false,
                              provider_config: { 'api_url' => 'http://evolution.test', 'api_key' => 'segredo', 'instance_name' => 'three',
                                                 'connection_state' => 'open', 'webhook_token' => 'token-secreto' })
  end
  let(:base) { "/api/v1/accounts/#{account.id}/inboxes/#{channel.inbox.id}" }
  let(:url) { "#{base}/outreach_policy" }

  describe 'controls' do
    it 'shows the connection and accepts limits from an administrator' do
      patch url, params: { policy: { daily_proactive_limit: 80, daily_new_contact_limit: 20, paused_at: Time.current } },
                 headers: admin.create_new_auth_token, as: :json

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['policy']).to include('daily_proactive_limit' => 80, 'paused_at' => nil)
      expect(response.parsed_body['connection']).to include('kind' => 'unofficial', 'state' => 'connected')
      expect(response.body).not_to include('segredo', 'token-secreto', 'evolution.test')
    end

    it 'pauses and resumes, saying who paused' do
      post "#{url}/pause", headers: admin.create_new_auth_token, as: :json
      expect(response.parsed_body['policy']).to include('pause_reason' => 'manual', 'paused_by' => admin.name)
      post "#{url}/resume", headers: admin.create_new_auth_token, as: :json
      expect(response.parsed_body['policy']['paused_at']).to be_nil
    end

    it 'refuses invalid values' do
      patch url, params: { policy: { daily_proactive_limit: 0 } }, headers: admin.create_new_auth_token, as: :json
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'refuses agents and other companies' do
      get url, headers: agent.create_new_auth_token, as: :json
      expect(response).to have_http_status(:unauthorized)

      other = create(:user, account: create(:account), role: :administrator)
      get "/api/v1/accounts/#{other.accounts.first.id}/inboxes/#{channel.inbox.id}/outreach_policy", headers: other.create_new_auth_token, as: :json
      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'evolution connection through the generic inbox API' do
    it 'cannot be created' do
      expect do
        post "/api/v1/accounts/#{account.id}/inboxes", headers: admin.create_new_auth_token, as: :json, params: {
          name: 'x', channel: { type: 'whatsapp', provider: 'evolution', provider_config: { api_url: 'http://169.254.169.254', api_key: 'k',
                                                                                            instance_name: 'de-outra-empresa' } }
        }
      end.not_to change(Channel::Whatsapp, :count)
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'cannot be pointed somewhere else, while the inbox itself is still editable' do
      patch base, headers: admin.create_new_auth_token, as: :json, params: {
        name: 'Loja', channel: { provider: 'whatsapp_cloud', phone_number: '+1', provider_config: { api_url: 'http://10.0.0.1', instance_name: 'outra' } }
      }

      expect(response).to have_http_status(:ok)
      expect(channel.reload.provider).to eq('evolution')
      expect(channel.provider_config).to include('api_url' => 'http://evolution.test', 'instance_name' => 'three', 'webhook_token' => 'token-secreto')
      expect(channel.inbox.reload.name).to eq('Loja')
    end

    it 'cannot be reached by switching an official channel' do
      official = create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false)
      patch "/api/v1/accounts/#{account.id}/inboxes/#{official.inbox.id}", headers: admin.create_new_auth_token, as: :json,
                                                                           params: { channel: { provider: 'evolution' } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(official.reload.provider).to eq('whatsapp_cloud')
    end
  end

  describe 'contact preference' do
    let(:contact) { create(:contact, account: account) }
    let(:preference_url) { "/api/v1/accounts/#{account.id}/contacts/#{contact.id}/communication_preference" }

    it 'records a decision with its origin and author' do
      patch preference_url, params: { preference: { decision: 'granted', source: 'form', note: 'Formulário do site' } },
                            headers: agent.create_new_auth_token, as: :json

      expect(response.parsed_body['marketing_status']).to eq('granted')
      expect(response.parsed_body['history'].first).to include('source' => 'form', 'note' => 'Formulário do site', 'recorded_by' => agent.name)
    end

    it 'refuses unknown decisions and contacts of other companies' do
      patch preference_url, params: { preference: { decision: 'talvez', source: 'form' } }, headers: agent.create_new_auth_token, as: :json
      expect(response).to have_http_status(:unprocessable_entity)

      foreign = create(:contact)
      get "/api/v1/accounts/#{account.id}/contacts/#{foreign.id}/communication_preference", headers: agent.create_new_auth_token, as: :json
      expect(response).to have_http_status(:not_found)
    end
  end

  it 'marks a message sent with an access token as coming from an integration' do
    conversation = create(:conversation, account: account, inbox: channel.inbox)
    post "/api/v1/accounts/#{account.id}/conversations/#{conversation.display_id}/messages",
         params: { content: 'oi' }, headers: { api_access_token: admin.access_token.token }, as: :json

    expect(conversation.messages.outgoing.last.additional_attributes['via_api']).to be true
  end
end
