require 'rails_helper'

RSpec.describe Channel::Whatsapp do
  let(:account) { create(:account) }
  let(:whatsapp_channel) do
    create(:channel_whatsapp,
           account: account,
           provider: 'evolution',
           phone_number: '+15551230000',
           provider_config: {
             'api_url' => 'https://evolution.example.com',
             'api_key' => 'evolution-key',
             'instance_name' => 'chatwoot-1'
           },
           validate_provider_config: false,
           sync_templates: false)
  end
  let(:provider) { instance_double(Whatsapp::Providers::EvolutionService) }

  before { allow(whatsapp_channel).to receive(:provider_service).and_return(provider) }

  describe '#send_template' do
    it 'reports the provider error when the send fails' do
      allow(provider).to receive(:send_template).and_return(nil)
      allow(provider).to receive(:last_error).and_return({ message: 'instance not found' })

      expect(whatsapp_channel.send_template('+15551234567', {}, nil)).to be_nil
      expect(whatsapp_channel.last_provider_error).to eq(message: 'instance not found')
    end

    it 'does not surface a stale provider error after a successful send' do
      # Providers like Evolution never clear last_error, so the wrapper must rely on
      # the response to decide whether an error is current.
      allow(provider).to receive(:send_template).and_return(nil, 'EVO-1')
      allow(provider).to receive(:last_error).and_return({ message: 'temporary failure' })

      whatsapp_channel.send_template('+15551234567', {}, nil)
      expect(whatsapp_channel.last_provider_error).to eq(message: 'temporary failure')

      expect(whatsapp_channel.send_template('+15559876543', {}, nil)).to eq('EVO-1')
      expect(whatsapp_channel.last_provider_error).to be_nil
    end
  end
end
