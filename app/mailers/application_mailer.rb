class ApplicationMailer < ActionMailer::Base
  include ActionView::Helpers::SanitizeHelper
  include EmailAddressParseable

  default from: ENV.fetch('MAILER_SENDER_EMAIL', 'EIXO <no-reply@example.com>')
  before_action { ensure_current_account(params.try(:[], :account)) }
  around_action :switch_locale
  layout 'mailer/base'
  # Fetch template from Database if available
  # Order: Account Specific > Installation Specific > Fallback to file
  prepend_view_path ::EmailTemplate.resolver
  append_view_path Rails.root.join('app/views/mailers')
  helper :frontend_urls
  helper do
    def global_config
      @global_config ||= GlobalConfig.get('BRAND_NAME', 'BRAND_URL')
    end
  end

  rescue_from(*ExceptionList::SMTP_EXCEPTIONS, with: :handle_smtp_exceptions)

  def smtp_config_set_or_development?
    GlobalSmtpConfig.configured? || Rails.env.development?
  end

  # Applies the SMTP configuration saved from Super Admin to every mail, keeping
  # the ENV-based default from the initializer as a fallback. The test environment
  # keeps ActionMailer's in-memory delivery so specs stay isolated.
  def mail(headers = {}, &)
    super(global_mail_overrides.merge(headers), &)
  end

  private

  # Uses the globally configured sender address (Super Admin SMTP screen or
  # MAILER_SENDER_EMAIL) with the account name shown as the friendly sender.
  def branded_from_address(account_name)
    sender = GlobalSmtpConfig.sender_email
    email = sender.present? ? parse_email(sender) : default_sender_email_address
    format_email_with_name(account_name, email)
  end

  def global_mail_overrides
    return {} if Rails.env.test?

    overrides = {}
    if GlobalSmtpConfig.database_configured?
      overrides[:delivery_method] = :smtp
      overrides[:delivery_method_options] = GlobalSmtpConfig.delivery_options
    end

    sender = GlobalSmtpConfig.sender_email
    overrides[:from] = sender if sender.present?
    overrides
  end

  def handle_smtp_exceptions(message)
    Rails.logger.warn 'Failed to send Email'
    Rails.logger.error "Exception: #{message}"
  end

  def send_mail_with_liquid(*)
    mail(*) do |format|
      format.text { liquid_text_body }
      format.html { render }
    end
  end

  def liquid_text_body
    body = EmailPlainText.from_html(render(formats: [:html], layout: false))
    locals = liquid_locals
    settings_url = locals[:notification_settings_url]
    return body if settings_url.blank?

    "#{body}\n\n#{locals[:mail_notification_preferences]} (#{settings_url})"
  end

  def liquid_droppables
    # Merge additional objects into this in your mailer
    # liquid template handler converts these objects into drop objects
    {
      account: Current.account,
      user: @agent,
      conversation: @conversation,
      inbox: @conversation&.inbox
    }
  end

  def liquid_locals
    global_config = GlobalConfig.get('BRAND_NAME', 'BRAND_URL')
    brand_name = global_config['BRAND_NAME'] || 'EIXO'
    locals = {
      global_config: global_config,
      mail_brand_name: brand_name,
      mail_brand_logo_url: mail_brand_logo_url(brand_name),
      mail_language: I18n.locale.to_s.tr('_', '-'),
      mail_notification_preferences: I18n.t('transactional_mail.notification_preferences'),
      action_url: @action_url
    }

    locals.merge({ attachment_url: @attachment_url }) if @attachment_url
    locals.merge({ failed_contacts: @failed_contacts, imported_contacts: @imported_contacts })
    locals
  end

  def mail_brand_logo_url(brand_name)
    return unless brand_name.match?(/\AEIXO(?: CRM)?\z/i)

    url = URI.parse(ENV.fetch('FRONTEND_URL', ''))
    return unless url.is_a?(URI::HTTP) && url.host.present?

    url.merge('/brand-assets/logo_email.png').to_s
  rescue URI::InvalidURIError
    nil
  end

  def locale_from_account(account)
    return unless account

    I18n.available_locales.map(&:to_s).include?(account.locale) ? account.locale : nil
  end

  def ensure_current_account(account)
    Current.reset
    Current.account = account if account.present?
  end

  def switch_locale(&)
    locale ||= locale_from_account(Current.account)
    locale ||= I18n.default_locale
    # ensure locale won't bleed into other requests
    # https://guides.rubyonrails.org/i18n.html#managing-the-locale-across-requests
    I18n.with_locale(locale, &)
  end
end
