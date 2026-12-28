if ENV['SENTRY_DSN'].present?
  Sentry.init do |config|
    config.dsn = ENV['SENTRY_DSN']
    config.enabled_environments = %w[staging production]

    # To activate performance monitoring, set one of these options.
    # We recommend adjusting the value in production:
    config.traces_sample_rate = 0.1 if ENV['ENABLE_SENTRY_TRANSACTIONS']

    config.excluded_exceptions += ['Rack::Timeout::RequestTimeoutException', 'MutexApplicationJob::LockAcquisitionError']

    # to track post data in sentry
    config.send_default_pii = true unless ENV['DISABLE_SENTRY_PII']

    # The SDK captures the original URL and headers before Rails filtering.
    filter_sensitive_request = lambda do |event, _hint|
      request = event.request
      next event unless request
      next if PixWebhookPathLogFilter.sensitive_path?(request.url.to_s)

      request.headers&.except!('Api-Access-Token', 'Authorization')
      event
    end
    config.before_send = filter_sensitive_request
    config.before_send_transaction = filter_sensitive_request
  end
end
