# Salesbot runs park on a wait (or an unanswered question) and rely on a scheduled
# ResumeJob to continue. That job is lost if the process restarts or the scheduled set is
# evicted, so this pass re-enqueues every run whose resume time has passed, and purges old
# finished runs. ResumeJob claims the run atomically, so a run reached by both the scheduled
# job and this sweep resumes exactly once.
class AutomationFlows::SweepJob < ApplicationJob
  queue_as :scheduled_jobs

  SWEEP_LIMIT = 1000

  def perform
    purged = AutomationFlowRun.purge_terminal!
    runs = AutomationFlowRun.due.for_enabled_accounts.order(:resume_at).limit(SWEEP_LIMIT).to_a
    runs.each { |run| AutomationFlows::ResumeJob.perform_later(run) }

    Rails.logger.info("[AutomationFlows::SweepJob] #{{ enqueued: runs.size, purged: purged }.to_json}")
  end
end
