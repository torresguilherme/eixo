# frozen_string_literal: true

class HostedDemo::Configuration
  class << self
    def enabled?
      ENV['EIXO_HOSTED_DEMO_INSTANCE'] == 'true'
    end

    def signup_enabled?
      enabled? && ENV['EIXO_DEMO_SIGNUP_ENABLED'] == 'true' && admission_configured?
    end

    def notice_email_enabled?
      enabled? && ENV['EIXO_DEMO_NOTICE_EMAIL_ENABLED'] == 'true' && GlobalSmtpConfig.configured?
    end

    def capacity
      Integer(ENV.fetch('EIXO_DEMO_MAX_RESERVED_ACCOUNTS', '0'), 10)
    end

    def policy_version
      ENV['EIXO_DEMO_POLICY_VERSION'].presence
    end

    def export_period
      days = Integer(ENV.fetch('EIXO_DEMO_EXPORT_DAYS', '7'), 10)
      raise ArgumentError, 'EIXO_DEMO_EXPORT_DAYS must be between 1 and 30' unless days.between?(1, 30)

      days.days
    end

    private

    def admission_configured?
      capacity.positive? && policy_version.present? && captcha_configured? &&
        GlobalSmtpConfig.configured? && (!Rails.env.production? || Rack::Attack.enabled)
    end

    def captcha_configured?
      %w[HCAPTCHA_SERVER_KEY HCAPTCHA_SITE_KEY].all? { |key| GlobalConfigService.load(key, '').present? }
    end
  end
end
