require 'rails_helper'

RSpec.describe 'Api::V1::Accounts::Evolution::InstancesController', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, account: account, role: :administrator) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:json_headers) { { 'Content-Type' => 'application/json' } }

  around do |example|
    with_modified_env EVOLUTION_API_URL: 'https://evolution.example.com', EVOLUTION_API_KEY: 'evolution-key' do
      example.run
    end
  end

  describe 'POST /api/v1/accounts/:account_id/evolution/instances' do
    let(:params) { { inbox_name: 'Sales WhatsApp', risk_acknowledged: true } }

    before do
      stub_request(:post, 'https://evolution.example.com/instance/create')
        .to_return(status: 201, body: { qrcode: { base64: 'QR' } }.to_json, headers: json_headers)
      stub_request(:get, %r{https://evolution\.example\.com/instance/connectionState/})
        .to_return(status: 200, body: { instance: { state: 'connecting' } }.to_json, headers: json_headers)
    end

    it 'creates the channel and inbox and returns the QR code for an administrator' do
      post "/api/v1/accounts/#{account.id}/evolution/instances",
           params: params, headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:created)
      body = response.parsed_body
      expect(body['qrcode']).to eq('base64' => 'QR')
      channel = Channel::Whatsapp.find(body['channel_id'])
      expect(channel.provider).to eq('evolution')
      expect(channel.phone_number).to be_nil
      expect(channel.provider_config['api_url']).to eq('https://evolution.example.com')
      expect(channel.inbox.id).to eq(body['inbox_id'])
    end

    it 'does not leak the Evolution API key in the response' do
      post "/api/v1/accounts/#{account.id}/evolution/instances",
           params: params, headers: administrator.create_new_auth_token, as: :json

      expect(response.body).not_to include('evolution-key')
    end

    it 'needs the confirmation about the unofficial connection and records who gave it' do
      post "/api/v1/accounts/#{account.id}/evolution/instances",
           params: params.except(:risk_acknowledged), headers: administrator.create_new_auth_token, as: :json
      expect(response).to have_http_status(:unprocessable_entity)
      expect(Channel::Whatsapp.count).to eq(0)

      post "/api/v1/accounts/#{account.id}/evolution/instances",
           params: params, headers: administrator.create_new_auth_token, as: :json
      expect(InboxOutreachPolicy.last).to have_attributes(risk_acknowledged_by_id: administrator.id, risk_acknowledged_at: be_present)
    end

    it 'refuses non-administrators' do
      post "/api/v1/accounts/#{account.id}/evolution/instances",
           params: params, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    it 'returns an error when the instance cannot be created' do
      stub_request(:post, 'https://evolution.example.com/instance/create').to_return(status: 500)

      post "/api/v1/accounts/#{account.id}/evolution/instances",
           params: params, headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'returns an error when the Evolution server is not configured' do
      with_modified_env EVOLUTION_API_URL: nil, EVOLUTION_API_KEY: nil do
        post "/api/v1/accounts/#{account.id}/evolution/instances",
             params: params, headers: administrator.create_new_auth_token, as: :json
      end

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'GET /api/v1/accounts/:account_id/evolution/instances/state' do
    let!(:channel) do
      create(
        :channel_whatsapp,
        account: account,
        provider: 'evolution',
        phone_number: nil,
        sync_templates: false,
        validate_provider_config: false,
        provider_config: {
          'api_url' => 'https://evolution.example.com',
          'api_key' => 'evolution-key',
          'instance_name' => 'chatwoot-1'
        }
      )
    end

    it 'returns the connection state and captures the number once paired' do
      stub_request(:get, 'https://evolution.example.com/instance/connectionState/chatwoot-1')
        .to_return(status: 200, body: { instance: { state: 'open' } }.to_json, headers: json_headers)
      stub_request(:get, 'https://evolution.example.com/instance/fetchInstances?instanceName=chatwoot-1')
        .to_return(status: 200, body: [{ number: '15551234567' }].to_json, headers: json_headers)

      get "/api/v1/accounts/#{account.id}/evolution/instances/state",
          params: { inbox_id: channel.inbox.id }, headers: administrator.create_new_auth_token

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['state']).to eq('open')
      expect(channel.reload.phone_number).to eq('15551234567')
    end

    it 'refuses inboxes from another account' do
      other_account = create(:account)
      other_admin = create(:user, account: other_account, role: :administrator)

      get "/api/v1/accounts/#{other_account.id}/evolution/instances/state",
          params: { inbox_id: channel.inbox.id }, headers: other_admin.create_new_auth_token

      expect(response).to have_http_status(:not_found)
    end
  end
end
