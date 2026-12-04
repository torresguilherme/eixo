require 'rails_helper'

RSpec.describe ApplicationMailer do
  describe '#smtp_config_set_or_development?' do
    it 'is true when the global SMTP config is set' do
      allow(GlobalSmtpConfig).to receive(:configured?).and_return(true)
      expect(described_class.new.smtp_config_set_or_development?).to be(true)
    end
  end

  describe 'global SMTP overrides' do
    it 'does not override the delivery method in the test environment' do
      allow(GlobalSmtpConfig).to receive(:database_configured?).and_return(true)

      expect(EmailDeliveryTestMailer.new.send(:global_mail_overrides)).to eq({})
    end

    it 'uses the saved SMTP delivery method and sender outside tests' do
      allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new('production'))
      allow(GlobalSmtpConfig).to receive(:database_configured?).and_return(true)
      allow(GlobalSmtpConfig).to receive(:delivery_options).and_return({ address: 'smtp.test', port: 2525 })
      allow(GlobalSmtpConfig).to receive(:sender_email).and_return('EIXO <no-reply@test.com>')

      overrides = EmailDeliveryTestMailer.new.send(:global_mail_overrides)

      expect(overrides[:delivery_method]).to eq(:smtp)
      expect(overrides[:delivery_method_options]).to eq({ address: 'smtp.test', port: 2525 })
      expect(overrides[:from]).to eq('EIXO <no-reply@test.com>')
    end

    it 'omits the sender when none is configured' do
      allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new('production'))
      allow(GlobalSmtpConfig).to receive(:database_configured?).and_return(true)
      allow(GlobalSmtpConfig).to receive(:delivery_options).and_return({ address: 'smtp.test' })
      allow(GlobalSmtpConfig).to receive(:sender_email).and_return(nil)

      expect(EmailDeliveryTestMailer.new.send(:global_mail_overrides)).not_to have_key(:from)
    end

    it 'applies the sender without overriding the delivery method when only the sender is set' do
      allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new('production'))
      allow(GlobalSmtpConfig).to receive(:database_configured?).and_return(false)
      allow(GlobalSmtpConfig).to receive(:sender_email).and_return('EIXO <no-reply@test.com>')

      overrides = EmailDeliveryTestMailer.new.send(:global_mail_overrides)

      expect(overrides).to eq({ from: 'EIXO <no-reply@test.com>' })
    end
  end
end
