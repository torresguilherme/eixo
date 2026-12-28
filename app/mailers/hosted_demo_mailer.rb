# frozen_string_literal: true

class HostedDemoMailer < ApplicationMailer
  include FrontendUrlsHelper
  def lifecycle_notice(notice)
    demo = notice.hosted_demo
    @notice_text = I18n.t("hosted_demo.notices.#{notice.kind}")
    @expiry = demo.expires_at.utc
    @retention_deadline = demo.retention_ends_at.utc
    @url = frontend_url("accounts/#{demo.account_id}/meus-dados")
    mail(to: demo.user.email, subject: I18n.t('hosted_demo.notice_subject'))
  end

  private

  def handle_smtp_exceptions(exception)
    raise exception
  end
end
