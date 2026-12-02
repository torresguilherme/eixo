require 'rails_helper'

describe Whatsapp::Evolution::InstanceService do
  subject(:service) { described_class.new(api_url: 'https://evolution.example.com/', api_key: 'evolution-key', instance_name: 'chatwoot-1') }

  let(:json_headers) { { 'Content-Type' => 'application/json' } }

  describe '#create' do
    it 'creates a Baileys instance and registers the webhook' do
      stub_request(:post, 'https://evolution.example.com/instance/create')
        .with(headers: { 'apikey' => 'evolution-key' })
        .to_return(status: 201, body: { qrcode: { base64: 'QR' } }.to_json, headers: json_headers)

      response = service.create(webhook_url: 'https://chatwoot.example.com/webhooks/evolution/1555?webhook_token=abc')

      expect(response.success?).to be(true)
      expect(a_request(:post, 'https://evolution.example.com/instance/create').with do |req|
        body = JSON.parse(req.body)
        events = body.dig('webhook', 'events')
        body['instanceName'] == 'chatwoot-1' &&
          body['integration'] == 'WHATSAPP-BAILEYS' &&
          body.dig('webhook', 'base64') == true &&
          body.dig('webhook', 'byEvents') == false &&
          events.include?('MESSAGES_UPSERT') &&
          events.include?('MESSAGES_DELETE') &&
          events.exclude?('SEND_MESSAGE')
      end).to have_been_made
    end
  end

  describe '#connect' do
    it 'fetches the QR code' do
      stub_request(:get, 'https://evolution.example.com/instance/connect/chatwoot-1')
        .to_return(status: 200, body: { base64: 'QR', code: 'code' }.to_json, headers: json_headers)

      expect(service.connect.parsed_response['base64']).to eq('QR')
    end
  end

  describe '#connection_state' do
    it 'reads the instance state' do
      stub_request(:get, 'https://evolution.example.com/instance/connectionState/chatwoot-1')
        .to_return(status: 200, body: { instance: { state: 'open' } }.to_json, headers: json_headers)

      expect(service.connection_state.parsed_response.dig('instance', 'state')).to eq('open')
    end
  end

  describe '#delete' do
    it 'deletes the instance with the API key header' do
      request = stub_request(:delete, 'https://evolution.example.com/instance/delete/chatwoot-1')
                .with(headers: { 'apikey' => 'evolution-key' })
                .to_return(status: 200)

      service.delete

      expect(request).to have_been_requested
    end
  end
end
