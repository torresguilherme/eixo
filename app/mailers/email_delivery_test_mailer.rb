class EmailDeliveryTestMailer < ApplicationMailer
  def delivery_test(email, name)
    return unless smtp_config_set_or_development?

    @recipient_name = name.presence || email
    send_mail_with_liquid(to: email, subject: I18n.t('super_admin.users.email_suppression.test_email.subject', brand_name: brand_name))
  end

  private

  def brand_name
    GlobalConfig.get_value('BRAND_NAME').presence || 'EIXO'
  end

  def liquid_locals
    super.merge(
      brand_name: brand_name,
      recipient_name: @recipient_name,
      email_heading: test_email_text('heading'),
      email_greeting: test_email_text('greeting', recipient_name: @recipient_name),
      email_message: test_email_text('message'),
      email_footer: test_email_text('footer')
    )
  end

  # The body follows the console language; the subject is translated in `delivery_test`.
  def test_email_text(key, **args)
    I18n.t("super_admin.users.email_suppression.test_email.body.#{key}", brand_name: brand_name, **args)
  end
end
