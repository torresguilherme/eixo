# frozen_string_literal: true

class HostedDemo::DispatchDeletionsJob < ApplicationJob
  queue_as :scheduled_jobs

  BATCH_SIZE = 30

  def perform
    return unless HostedDemo::Configuration.enabled?

    ids = HostedDemo.ready_for_deletion(Time.current).order(:id).limit(BATCH_SIZE).pluck(:id)
    ActiveJob.perform_all_later(ids.map { |id| HostedDemo::DeleteWorkspaceJob.new(id) })
  end
end
