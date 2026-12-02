require 'rails_helper'

RSpec.describe Webhooks::EvolutionEventsJob do
  subject(:job) { described_class.new }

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

  describe 'messages.upsert' do
    it 'creates an inbound message' do
      job.perform(
        phone_number: channel.phone_number,
        event: 'messages.upsert',
        instance: 'chatwoot-1',
        data: {
          key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: false, id: 'M1' },
          pushName: 'Jane',
          message: { conversation: 'hello' },
          messageTimestamp: '1704067200'
        }
      )

      expect(channel.inbox.messages.last.content).to eq('hello')
    end

    it 'ignores messages sent from the device (fromMe)' do
      expect do
        job.perform(
          phone_number: channel.phone_number,
          event: 'messages.upsert',
          data: { key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: true, id: 'M2' }, message: { conversation: 'out' } }
        )
      end.not_to(change { channel.inbox.messages.count })
    end

    it 'accepts the uppercased event name' do
      job.perform(
        phone_number: channel.phone_number,
        event: 'MESSAGES_UPSERT',
        data: { key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: false, id: 'M3' }, message: { conversation: 'upper' } }
      )

      expect(channel.inbox.messages.last.content).to eq('upper')
    end
  end

  describe 'messages.update' do
    it 'moves the message to read' do
      message = create(:message, inbox: channel.inbox, message_type: :outgoing, content: 'sent', source_id: 'M1', status: :sent)

      job.perform(
        phone_number: channel.phone_number,
        event: 'messages.update',
        data: { key: { id: 'M1' }, status: 'READ' }
      )

      expect(message.reload.status).to eq('read')
    end

    it 'handles an array of updates' do
      message = create(:message, inbox: channel.inbox, message_type: :outgoing, content: 'sent', source_id: 'M2', status: :sent)

      job.perform(
        phone_number: channel.phone_number,
        event: 'messages.update',
        data: [{ key: { id: 'M2' }, status: 'DELIVERY_ACK' }]
      )

      expect(message.reload.status).to eq('delivered')
    end
  end

  describe 'messages.delete' do
    it 'empties the deleted message and marks it as deleted' do
      message = create(:message, inbox: channel.inbox, message_type: :incoming, content: 'secret', source_id: 'M1')

      job.perform(
        phone_number: channel.phone_number,
        event: 'messages.delete',
        data: { key: { remoteJid: '15551234567@s.whatsapp.net', fromMe: false, id: 'M1' } }
      )

      expect(message.reload.content).to eq(I18n.t('conversations.messages.deleted'))
      expect(message.deleted).to be(true)
    end

    it 'ignores a delete for an unknown message' do
      expect do
        job.perform(phone_number: channel.phone_number, event: 'messages.delete', data: { key: { id: 'M0' } })
      end.not_to(change { channel.inbox.messages.count })
    end
  end

  describe 'connection.update' do
    it 'persists the connection state' do
      job.perform(phone_number: channel.phone_number, event: 'connection.update', data: { state: 'open' })

      expect(channel.reload.provider_config['connection_state']).to eq('open')
    end
  end

  describe 'qrcode.updated' do
    it 'marks the connection as still pairing' do
      job.perform(phone_number: channel.phone_number, event: 'qrcode.updated', data: { qrcode: { base64: 'QR' } })

      expect(channel.reload.provider_config['connection_state']).to eq('connecting')
    end
  end

  it 'ignores events from an unknown phone number' do
    expect { job.perform(phone_number: '+10000000000', event: 'messages.upsert', data: {}) }.not_to raise_error
  end
end
