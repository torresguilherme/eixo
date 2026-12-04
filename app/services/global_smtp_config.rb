# Resolves the outgoing SMTP configuration saved from the Super Admin
# (`Super Admin → Settings → SMTP`) out of InstallationConfig, falling back to the
# environment variables used by the boot-time ActionMailer configuration.
#
# Installation values win over the environment so an operator can change the SMTP
# server from the UI without recreating the web/worker containers.
class GlobalSmtpConfig
  DEFAULT_PORT = 587
  DEFAULT_AUTHENTICATION = 'login'.freeze
  DEFAULT_ENABLE_STARTTLS_AUTO = true

  class << self
    def configured?
      address.present?
    end

    # True only when the SMTP server was set from Super Admin (InstallationConfig).
    # Used by the mailer to decide whether to override the boot-time ENV settings.
    def database_configured?
      GlobalConfig.get_value('SMTP_ADDRESS').present?
    end

    def address
      string_value('SMTP_ADDRESS')
    end

    def sender_email
      string_value('MAILER_SENDER_EMAIL')
    end

    def delivery_options
      {
        address: address,
        port: port,
        user_name: string_value('SMTP_USERNAME'),
        password: string_value('SMTP_PASSWORD'),
        domain: string_value('SMTP_DOMAIN'),
        authentication: authentication,
        enable_starttls_auto: enable_starttls_auto,
        openssl_verify_mode: string_value('SMTP_OPENSSL_VERIFY_MODE'),
        open_timeout: open_timeout,
        read_timeout: read_timeout
      }.compact
    end

    private

    def port
      (string_value('SMTP_PORT') || DEFAULT_PORT).to_i
    end

    def authentication
      (string_value('SMTP_AUTHENTICATION').presence || DEFAULT_AUTHENTICATION).to_sym
    end

    def enable_starttls_auto
      boolean_value('SMTP_ENABLE_STARTTLS_AUTO', DEFAULT_ENABLE_STARTTLS_AUTO)
    end

    def open_timeout
      ENV.fetch('SMTP_OPEN_TIMEOUT', 15).to_i
    end

    def read_timeout
      ENV.fetch('SMTP_READ_TIMEOUT', 30).to_i
    end

    def string_value(name)
      config_value = GlobalConfig.get_value(name)
      return config_value.to_s if config_value.present?

      ENV.fetch(name, nil).presence
    end

    def boolean_value(name, default)
      config_value = GlobalConfig.get_value(name)
      return ActiveModel::Type::Boolean.new.cast(config_value) if config_value.present? || config_value == false

      env_value = ENV.fetch(name, nil)
      return ActiveModel::Type::Boolean.new.cast(env_value) if env_value.present?

      default
    end
  end
end
