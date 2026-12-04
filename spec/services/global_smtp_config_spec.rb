require 'rails_helper'

RSpec.describe GlobalSmtpConfig do
  around do |example|
    GlobalConfig.clear_cache
    example.run
    GlobalConfig.clear_cache
  end

  def set_config(name, value)
    config = InstallationConfig.find_or_initialize_by(name: name)
    config.value = value
    config.locked = false
    config.save!
    GlobalConfig.clear_cache
  end

  describe '.configured?' do
    it 'is false when neither the database nor the environment sets an address' do
      with_modified_env SMTP_ADDRESS: nil do
        expect(described_class.configured?).to be(false)
      end
    end

    it 'is true when the environment sets an address' do
      with_modified_env SMTP_ADDRESS: 'smtp.env.test' do
        expect(described_class.configured?).to be(true)
      end
    end

    it 'is true when the database sets an address' do
      set_config('SMTP_ADDRESS', 'smtp.db.test')

      with_modified_env SMTP_ADDRESS: nil do
        expect(described_class.configured?).to be(true)
      end
    end
  end

  describe '.delivery_options' do
    it 'prefers the database value over the environment' do
      set_config('SMTP_ADDRESS', 'smtp.db.test')
      set_config('SMTP_PORT', '2525')

      with_modified_env SMTP_ADDRESS: 'smtp.env.test', SMTP_PORT: '587' do
        expect(described_class.delivery_options).to include(address: 'smtp.db.test', port: 2525)
      end
    end

    it 'falls back to the environment when the database value is blank' do
      set_config('SMTP_ADDRESS', nil)

      with_modified_env SMTP_ADDRESS: 'smtp.env.test' do
        expect(described_class.delivery_options).to include(address: 'smtp.env.test')
      end
    end

    it 'applies defaults for port, authentication and STARTTLS' do
      set_config('SMTP_ADDRESS', 'smtp.db.test')

      with_modified_env SMTP_PORT: nil, SMTP_AUTHENTICATION: nil, SMTP_ENABLE_STARTTLS_AUTO: nil do
        expect(described_class.delivery_options).to include(port: 587, authentication: :login, enable_starttls_auto: true)
      end
    end

    it 'casts a stored boolean value' do
      set_config('SMTP_ADDRESS', 'smtp.db.test')
      set_config('SMTP_ENABLE_STARTTLS_AUTO', 'false')

      expect(described_class.delivery_options).to include(enable_starttls_auto: false)
    end

    it 'includes the credentials and authentication when provided' do
      set_config('SMTP_ADDRESS', 'smtp.db.test')
      set_config('SMTP_USERNAME', 'user@test.com')
      set_config('SMTP_PASSWORD', 'secret')
      set_config('SMTP_DOMAIN', 'test.com')
      set_config('SMTP_AUTHENTICATION', 'plain')

      expect(described_class.delivery_options).to include(
        user_name: 'user@test.com', password: 'secret', domain: 'test.com', authentication: :plain
      )
    end
  end

  describe '.sender_email' do
    it 'prefers the database value and falls back to the environment' do
      with_modified_env MAILER_SENDER_EMAIL: 'ENV <env@test.com>' do
        expect(described_class.sender_email).to eq('ENV <env@test.com>')
      end

      set_config('MAILER_SENDER_EMAIL', 'DB <db@test.com>')
      expect(described_class.sender_email).to eq('DB <db@test.com>')
    end
  end
end
