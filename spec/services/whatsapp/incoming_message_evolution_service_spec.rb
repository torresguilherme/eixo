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
end
