# Marks pending Pix charges whose expiry passed as expired, so the dashboard and
# the public page stop offering a code that can no longer be trusted as current.
# Runs on the sidekiq cron schedule; a bounded batch keeps each run short and the
# next run picks up the remainder.
class Pix::ExpireOverdueChargesJob < ApplicationJob
  queue_as :scheduled_jobs

  BATCH_SIZE = 500

  def perform
    PixCharge.pending.where(expires_at: ..Time.current).limit(BATCH_SIZE).each(&:expired!)
  end
end
