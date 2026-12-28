# frozen_string_literal: true

class HostedDemo::DispatchNoticesJob < ApplicationJob
  queue_as :scheduled_jobs

  BATCH_SIZE = 30

  def perform
    return unless HostedDemo::Configuration.notice_email_enabled?

    ids = HostedDemoNotice.due(Time.current).order(:due_at).limit(BATCH_SIZE).pluck(:id)
    ActiveJob.perform_all_later(ids.map { |id| HostedDemo::DeliverNoticeJob.new(id) })
  end
end
