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

    it 'sends attachments as base64 so Evolution does not need to fetch a Chatwoot URL' do
      message = create(:message, message_type: :outgoing, content: 'Look at this', inbox: whatsapp_channel.inbox)
      attachment = message.attachments.new(account_id: message.account_id, file_type: :image)
      attachment.file.attach(io: Rails.root.join('spec/assets/avatar.png').open, filename: 'avatar.png', content_type: 'image/png')
      attachment.save!

      expected_body = {
        number: '15551234567',
        mediatype: 'image',
        media: attachment.file.blob.open { |file| Base64.strict_encode64(file.read) },
        fileName: 'avatar.png',
        caption: 'Look at this'
      }

      stub_request(:post, 'https://evolution.example.com/message/sendMedia/chatwoot-1')
        .with(headers: { 'apikey' => 'evolution-key' }, body: expected_body)
        .to_return(status: 201, body: { key: { id: 'EVO-MEDIA' } }.to_json, headers: json_headers)

      expect(service.send_message('+15551234567', message)).to eq('EVO-MEDIA')
    end

    it 'omits the caption when an attachment has no text' do
      message = create(:message, message_type: :outgoing, content: nil, inbox: whatsapp_channel.inbox)
      attachment = message.attachments.new(account_id: message.account_id, file_type: :image)
      attachment.file.attach(io: Rails.root.join('spec/assets/avatar.png').open, filename: 'avatar.png', content_type: 'image/png')
      attachment.save!

      expected_body = {
        number: '15551234567',
        mediatype: 'image',
        media: attachment.file.blob.open { |file| Base64.strict_encode64(file.read) },
        fileName: 'avatar.png'
      }

      stub_request(:post, 'https://evolution.example.com/message/sendMedia/chatwoot-1')
        .with(headers: { 'apikey' => 'evolution-key' }, body: expected_body)
        .to_return(status: 201, body: { key: { id: 'EVO-NOCAP' } }.to_json, headers: json_headers)

      expect(service.send_message('+15551234567', message)).to eq('EVO-NOCAP')
    end

    it 'surfaces the message from the flat error body Evolution returns' do
      message = create(:message, message_type: :outgoing, content: 'Look at this', inbox: whatsapp_channel.inbox)

      stub_request(:post, 'https://evolution.example.com/message/sendText/chatwoot-1')
        .to_return(
          status: 400,
          body: { status: 400, error: 'Bad Request', response: { message: ['Owned media must be a url or base64'] } }.to_json,
          headers: json_headers
        )

      expect { service.send_message('+15551234567', message) }.not_to raise_error
      expect(message.reload.status).to eq('failed')
      expect(message.external_error).to eq('Owned media must be a url or base64')
    end
  end

  describe '#owner_number' do
    it 'reads the paired number from fetchInstances' do
      stub_request(:get, 'https://evolution.example.com/instance/fetchInstances?instanceName=chatwoot-1')
        .with(headers: { 'apikey' => 'evolution-key' })
        .to_return(status: 200, body: [{ number: '15551234567' }].to_json, headers: json_headers)

      expect(service.owner_number).to eq('15551234567')
    end

    it 'falls back to the JID owner when number is blank' do
      stub_request(:get, 'https://evolution.example.com/instance/fetchInstances?instanceName=chatwoot-1')
        .to_return(status: 200, body: [{ ownerJid: '15551234567@s.whatsapp.net' }].to_json, headers: json_headers)

      expect(service.owner_number).to eq('15551234567')
    end

    it 'returns nil while the instance is not paired' do
      stub_request(:get, 'https://evolution.example.com/instance/fetchInstances?instanceName=chatwoot-1')
        .to_return(status: 200, body: [].to_json, headers: json_headers)

      expect(service.owner_number).to be_nil
    end
  end

  describe '#fetch_contact_profile' do
    it 'returns the saved name and profile picture' do
      stub_request(:post, 'https://evolution.example.com/chat/fetchProfile/chatwoot-1')
        .with(headers: { 'apikey' => 'evolution-key' }, body: { number: '15551234567' }.to_json)
        .to_return(
          status: 200,
          body: { wuid: '15551234567@s.whatsapp.net', name: 'Saved Name', picture: 'https://evolution.example.com/p.jpg' }.to_json,
          headers: json_headers
        )

      expect(service.fetch_contact_profile('+15551234567')).to eq({ name: 'Saved Name', picture: 'https://evolution.example.com/p.jpg' })
    end

    it 'accepts the profilePictureUrl key some releases return' do
      stub_request(:post, 'https://evolution.example.com/chat/fetchProfile/chatwoot-1')
        .to_return(status: 200, body: { profilePictureUrl: 'https://evolution.example.com/p.jpg' }.to_json, headers: json_headers)

      expect(service.fetch_contact_profile('+15551234567')).to eq({ picture: 'https://evolution.example.com/p.jpg' })
    end

    it 'returns nil when Evolution has no profile for the number' do
      stub_request(:post, 'https://evolution.example.com/chat/fetchProfile/chatwoot-1')
        .to_return(status: 200, body: {}.to_json, headers: json_headers)

      expect(service.fetch_contact_profile('+15551234567')).to be_nil
    end

    it 'returns nil instead of holding the message when Evolution times out' do
      stub_request(:post, 'https://evolution.example.com/chat/fetchProfile/chatwoot-1').to_timeout

      expect(service.fetch_contact_profile('+15551234567')).to be_nil
    end

    it 'bounds the lookup with a short timeout' do
      allow(HTTParty).to receive(:post).and_call_original
      stub_request(:post, 'https://evolution.example.com/chat/fetchProfile/chatwoot-1').to_return(status: 404, body: '{}')

      service.fetch_contact_profile('+15551234567')

      expect(HTTParty).to have_received(:post).with(anything, hash_including(timeout: described_class::PROFILE_LOOKUP_TIMEOUT))
    end
  end

  describe '#sync_templates' do
    it 'only refreshes the channel timestamp' do
      expect { service.sync_templates }.to(change { whatsapp_channel.reload.message_templates_last_updated })
    end
  end
end
