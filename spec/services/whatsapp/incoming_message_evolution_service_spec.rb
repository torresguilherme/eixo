require 'rails_helper'

describe Whatsapp::IncomingMessageEvolutionService do
  let!(:channel) do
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
  let(:inbox) { channel.inbox }

  before do
    # Inbound processing backfills the contact profile (name and picture) from
    # Evolution. Individual examples refine this stub when they assert on it.
    stub_request(:post, 'https://evolution.example.com/chat/fetchProfile/chatwoot-1')
      .to_return(status: 200, body: {}.to_json, headers: { 'Content-Type' => 'application/json' })
  end

  after do
    # The atomic dedup lock lives in Redis and is not rolled back by
    # transactional fixtures. Clean up any keys created during the test.
    Redis::Alfred.scan_each(match: 'MESSAGE_SOURCE_KEY::*') do |key|
      Redis::Alfred.delete(key)
    end
  end

  def perform_with(data)
    described_class.new(inbox: inbox, params: { event: 'messages.upsert', instance: 'chatwoot-1', data: data }.with_indifferent_access).perform
  end

  it 'creates a contact, conversation and text message' do
    perform_with(
      key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: false, id: 'TEXT-1' },
      pushName: 'Jane Doe',
      message: { conversation: 'Hello there' },
      messageType: 'conversation',
      messageTimestamp: '1704067200'
    )

    message = inbox.messages.last
    expect(message.content).to eq('Hello there')
    expect(message.source_id).to eq('TEXT-1')
    expect(message.message_type).to eq('incoming')
    expect(message.conversation.contact.name).to eq('Jane Doe')
  end

  it 'handles an extended text message' do
    perform_with(
      key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: false, id: 'TEXT-2' },
      message: { extendedTextMessage: { text: 'Extended' } },
      messageTimestamp: '1704067200'
    )

    expect(inbox.messages.last.content).to eq('Extended')
  end

  it 'reads the text of a business template message' do
    perform_with(
      key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: false, id: 'TPL-1' },
      message: {
        templateMessage: {
          hydratedTemplate: {
            hydratedContentText: 'Sua fatura chegou',
            hydratedFooterText: 'Rodapé'
          }
        }
      },
      messageTimestamp: '1704067200'
    )

    expect(inbox.messages.last.content).to eq('Sua fatura chegou')
  end

  it 'unwraps a view-once image into an attachment' do
    perform_with(
      key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: false, id: 'VONCE-1' },
      message: {
        viewOnceMessageV2: {
          message: {
            imageMessage: {
              mimetype: 'image/jpeg',
              fileName: 'once.jpg',
              base64: Base64.encode64('fake-image-bytes')
            }
          }
        }
      },
      messageTimestamp: '1704067200'
    )

    message = inbox.messages.last
    expect(message.attachments.count).to eq(1)
    expect(message.attachments.first.file_type).to eq('image')
  end

  it 'decodes an inline base64 image into an attachment' do
    perform_with(
      key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: false, id: 'IMG-1' },
      pushName: 'Jane Doe',
      message: {
        imageMessage: { caption: 'A caption', mimetype: 'image/jpeg', fileName: 'photo.jpg', base64: Base64.encode64('fake-image-bytes') }
      },
      messageTimestamp: '1704067200'
    )

    message = inbox.messages.last
    expect(message.attachments.count).to eq(1)
    expect(message.attachments.first.file_type).to eq('image')
    expect(message.content).to eq('A caption')
  end

  describe 'contact profile backfill' do
    it 'fills the saved name and queues the picture when the webhook had no name' do
      stub_request(:post, 'https://evolution.example.com/chat/fetchProfile/chatwoot-1')
        .with(body: { number: '15551234567' }.to_json)
        .to_return(
          status: 200,
          body: { name: 'Contato Salvo', picture: 'https://evolution.example.com/pic.jpg' }.to_json,
          headers: { 'Content-Type' => 'application/json' }
        )

      expect(Avatar::AvatarFromUrlJob).to receive(:perform_later).with(kind_of(Contact), 'https://evolution.example.com/pic.jpg')

      perform_with(
        key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: false, id: 'PROFILE-1' },
        message: { conversation: 'Oi' },
        messageTimestamp: '1704067200'
      )

      expect(inbox.contacts.last.name).to eq('Contato Salvo')
      expect(inbox.contacts.last.phone_number).to eq('+15551234567')
    end

    it 'keeps the pushName instead of overwriting it with the address book name' do
      stub_request(:post, 'https://evolution.example.com/chat/fetchProfile/chatwoot-1')
        .to_return(status: 200, body: { name: 'Nome da Agenda' }.to_json, headers: { 'Content-Type' => 'application/json' })

      perform_with(
        key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: false, id: 'PROFILE-2' },
        pushName: 'Jane Doe',
        message: { conversation: 'Oi' },
        messageTimestamp: '1704067200'
      )

      expect(inbox.contacts.last.name).to eq('Jane Doe')
    end

    it 'does not look the profile up again inside the sync window' do
      request = stub_request(:post, 'https://evolution.example.com/chat/fetchProfile/chatwoot-1')
                .to_return(status: 200, body: {}.to_json, headers: { 'Content-Type' => 'application/json' })

      perform_with(key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: false, id: 'PROFILE-3' }, message: { conversation: 'um' },
                   messageTimestamp: '1704067200')
      perform_with(key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: false, id: 'PROFILE-4' }, message: { conversation: 'dois' },
                   messageTimestamp: '1704067201')

      expect(request).to have_been_requested.once
    end
  end
end
