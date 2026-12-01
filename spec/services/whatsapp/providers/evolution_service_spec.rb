require 'rails_helper'

describe Whatsapp::Providers::EvolutionService do
  subject(:service) { described_class.new(whatsapp_channel: whatsapp_channel) }

  let!(:whatsapp_channel) do
    create(
      :channel_whatsapp,
      provider: 'evolution',
      sync_templates: false,
      validate_provider_config: false,
      provider_config: {
        'api_url' => 'https://evolution.example.com',
        'api_key' => 'evolution-key',
        'instance_name' => 'chatwoot-1'
      }
    )
  end
  let(:json_headers) { { 'Content-Type' => 'application/json' } }

  describe '#validate_provider_config?' do
    it 'is true when the instance is reachable' do
      stub_request(:get, 'https://evolution.example.com/instance/connectionState/chatwoot-1')
        .with(headers: { 'apikey' => 'evolution-key' })
        .to_return(status: 200, body: { instance: { state: 'connecting' } }.to_json, headers: json_headers)

      expect(service.validate_provider_config?).to be(true)
    end

    it 'is false when the instance does not exist' do
      stub_request(:get, 'https://evolution.example.com/instance/connectionState/chatwoot-1').to_return(status: 404)

      expect(service.validate_provider_config?).to be(false)
    end
  end

  describe '#send_message' do
    it 'sends a text message and returns the provider id' do
      message = create(:message, message_type: :outgoing, content: 'Hello there', inbox: whatsapp_channel.inbox)

      stub_request(:post, 'https://evolution.example.com/message/sendText/chatwoot-1')
        .with(headers: { 'apikey' => 'evolution-key' }, body: { number: '15551234567', text: 'Hello there' }.to_json)
        .to_return(status: 201, body: { key: { id: 'EVO-123' } }.to_json, headers: json_headers)

      expect(service.send_message('+15551234567', message)).to eq('EVO-123')
    end

    it 'marks the message as failed when Evolution returns an error' do
      message = create(:message, message_type: :outgoing, content: 'Hello there', inbox: whatsapp_channel.inbox)

      stub_request(:post, 'https://evolution.example.com/message/sendText/chatwoot-1')
        .to_return(status: 400, body: { message: 'instance not found' }.to_json, headers: json_headers)

      expect(service.send_message('+15551234567', message)).to be_nil
      expect(message.reload.status).to eq('failed')
      expect(message.external_error).to eq('instance not found')
    end

    it 'sends the rendered template as a plain text message' do
      message = create(:message, message_type: :outgoing, content: 'Campaign body', inbox: whatsapp_channel.inbox)

      stub_request(:post, 'https://evolution.example.com/message/sendText/chatwoot-1')
        .with(body: { number: '15551234567', text: 'Campaign body' }.to_json)
        .to_return(status: 200, body: { key: { id: 'EVO-999' } }.to_json, headers: json_headers)

      expect(service.send_template('+15551234567', {}, message)).to eq('EVO-999')
    end
  end

  describe '#sync_templates' do
    it 'only refreshes the channel timestamp' do
      expect { service.sync_templates }.to(change { whatsapp_channel.reload.message_templates_last_updated })
    end
  end
end
