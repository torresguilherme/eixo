require 'rails_helper'

describe Whatsapp::Evolution::ChannelCreationService do
  subject(:service) do
    described_class.new(
      account,
      inbox_name: 'Sales WhatsApp',
      api_url: 'https://evolution.example.com',
      api_key: 'evolution-key'
    )
  end

  let(:account) { create(:account) }
  let(:json_headers) { { 'Content-Type' => 'application/json' } }

  before do
    stub_request(:post, 'https://evolution.example.com/instance/create')
      .to_return(status: 201, body: { qrcode: { base64: 'QR' } }.to_json, headers: json_headers)
    stub_request(:get, %r{https://evolution\.example\.com/instance/connectionState/chatwoot-\d+-[0-9a-f]+})
      .to_return(status: 200, body: { instance: { state: 'connecting' } }.to_json, headers: json_headers)
  end

  it 'provisions the instance, channel and inbox without a phone number' do
    result = service.perform

    channel = result[:channel]
    expect(channel.provider).to eq('evolution')
    expect(channel.phone_number).to be_nil
    expect(channel.provider_config['instance_name']).to match(/\Achatwoot-#{account.id}-[0-9a-f]+\z/)
    expect(channel.provider_config['webhook_token']).to be_present
    expect(channel.inbox.name).to eq('Sales WhatsApp')
    expect(channel.inbox.account).to eq(account)
  end

  it 'registers the Chatwoot webhook under the instance name with the token' do
    channel = service.perform[:channel]

    expect(a_request(:post, 'https://evolution.example.com/instance/create').with do |req|
      url = JSON.parse(req.body).dig('webhook', 'url')
      url.include?("/webhooks/evolution/#{channel.provider_config['instance_name']}?webhook_token=#{channel.provider_config['webhook_token']}")
    end).to have_been_made
  end

  it 'uses EVOLUTION_WEBHOOK_URL as the callback base when it is set' do
    with_modified_env EVOLUTION_WEBHOOK_URL: 'http://rails:3000', FRONTEND_URL: 'https://crm.example.com' do
      service.perform

      expect(a_request(:post, 'https://evolution.example.com/instance/create').with do |req|
        JSON.parse(req.body).dig('webhook', 'url').start_with?('http://rails:3000/webhooks/evolution/')
      end).to have_been_made
    end
  end

  it 'falls back to FRONTEND_URL when EVOLUTION_WEBHOOK_URL is unset' do
    with_modified_env EVOLUTION_WEBHOOK_URL: nil, FRONTEND_URL: 'https://crm.example.com' do
      service.perform

      expect(a_request(:post, 'https://evolution.example.com/instance/create').with do |req|
        JSON.parse(req.body).dig('webhook', 'url').start_with?('https://crm.example.com/webhooks/evolution/')
      end).to have_been_made
    end
  end

  it 'returns the QR code from the instance creation response' do
    expect(service.perform[:qrcode]).to eq('base64' => 'QR')
  end

  it 'refuses to create an inbox without a name' do
    service = described_class.new(account, inbox_name: '', api_url: 'https://evolution.example.com', api_key: 'evolution-key')

    expect { service.perform }.to raise_error(ArgumentError, /inbox name/i)
  end
end
