# frozen_string_literal: true

class HostedDemo::DeliverNoticeJob < ApplicationJob
  queue_as :mailers

  def perform(notice_id)
    return unless HostedDemo::Configuration.notice_email_enabled?

    notice = HostedDemoNotice.find_by(id: notice_id)
    return unless notice&.claim!(Time.current)

    HostedDemoMailer.with(account: notice.hosted_demo.account).lifecycle_notice(notice).deliver_now
    notice.update!(delivered_at: Time.current)
  rescue Errno::ECONNREFUSED
    notice.retry_refused_connection!
  rescue *ExceptionList::SMTP_EXCEPTIONS => e
    Rails.logger.warn("Hosted demo notice #{notice_id} SMTP outcome uncertain: #{e.class}")
  end
end
