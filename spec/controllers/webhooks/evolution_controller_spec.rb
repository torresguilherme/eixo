require 'rails_helper'

RSpec.describe 'Webhooks::EvolutionController', type: :request do
  let!(:channel) do
    create(
      :channel_whatsapp,
      provider: 'evolution',
      sync_templates: false,
      validate_provider_config: false,
      provider_config: {
        'api_url' => 'https://evolution.example.com',
        'api_key' => 'evolution-key',
        'instance_name' => 'chatwoot-1',
        'webhook_token' => 'evolution-webhook-token'
      }
    )
  end

  let(:payload) do
    {
      event: 'messages.upsert',
      instance: 'chatwoot-1',
      data: { key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: false, id: 'M1' }, message: { conversation: 'hi' } }
    }
  end

  let(:instance_name) { channel.provider_config['instance_name'] }

  it 'accepts a payload with a valid token and enqueues the job' do
    expect do
      post "/webhooks/evolution/#{instance_name}?webhook_token=evolution-webhook-token",
           params: payload.to_json, headers: { 'CONTENT_TYPE' => 'application/json' }
    end.to have_enqueued_job(Webhooks::EvolutionEventsJob)

    expect(response).to have_http_status(:ok)
  end

  it 'rejects a payload without a token' do
    post "/webhooks/evolution/#{instance_name}",
         params: payload.to_json, headers: { 'CONTENT_TYPE' => 'application/json' }

    expect(response).to have_http_status(:unauthorized)
  end

  it 'rejects a payload with a wrong token' do
    post "/webhooks/evolution/#{instance_name}?webhook_token=wrong",
         params: payload.to_json, headers: { 'CONTENT_TYPE' => 'application/json' }

    expect(response).to have_http_status(:unauthorized)
  end

  it 'rejects an unknown instance' do
    post '/webhooks/evolution/unknown-instance?webhook_token=evolution-webhook-token',
         params: payload.to_json, headers: { 'CONTENT_TYPE' => 'application/json' }

    expect(response).to have_http_status(:unauthorized)
  end
end
