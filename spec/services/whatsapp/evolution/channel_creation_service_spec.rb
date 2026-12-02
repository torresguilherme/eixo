require 'rails_helper'

describe Whatsapp::Evolution::ChannelCreationService do
  subject(:service) do
    described_class.new(
      account,
      inbox_name: 'Sales WhatsApp',
      phone_number: phone_number,
      api_url: 'https://evolution.example.com',
      api_key: 'evolution-key'
    )
  end

  let(:account) { create(:account) }
  let(:phone_number) { '+15550001111' }
  let(:json_headers) { { 'Content-Type' => 'application/json' } }

  before do
    stub_request(:post, 'https://evolution.example.com/instance/create')
      .to_return(status: 201, body: { qrcode: { base64: 'QR' } }.to_json, headers: json_headers)
    stub_request(:get, %r{https://evolution\.example\.com/instance/connectionState/chatwoot-\d+-[0-9a-f]+})
      .to_return(status: 200, body: { instance: { state: 'connecting' } }.to_json, headers: json_headers)
  end

  it 'provisions the instance, channel and inbox' do
    result = service.perform

    channel = result[:channel]
    expect(channel.provider).to eq('evolution')
    expect(channel.provider_config['instance_name']).to match(/\Achatwoot-#{account.id}-[0-9a-f]+\z/)
    expect(channel.provider_config['webhook_token']).to be_present
    expect(channel.inbox.name).to eq('Sales WhatsApp')
    expect(channel.inbox.account).to eq(account)
  end

  it 'registers the Chatwoot webhook with the token on Evolution' do
    service.perform

    expect(a_request(:post, 'https://evolution.example.com/instance/create').with do |req|
      url = JSON.parse(req.body).dig('webhook', 'url')
      url.include?("/webhooks/evolution/#{ERB::Util.url_encode(phone_number)}") || url.include?("/webhooks/evolution/#{phone_number}")
    end).to have_been_made
  end

  it 'returns the QR code from the instance creation response' do
    expect(service.perform[:qrcode]).to eq('base64' => 'QR')
  end

  context 'when a channel already exists for the phone number' do
    before { create(:channel_whatsapp, phone_number: phone_number, provider: 'default', sync_templates: false, validate_provider_config: false) }

    it 'refuses to create a duplicate' do
      expect { service.perform }.to raise_error(RuntimeError, /already exists/i)
    end
  end
end
