# Resumes a flow run that was parked on a wait step. It claims the run atomically before
# driving it, so the scheduled fast path and the periodic sweep cannot both resume the same
# run and replay the steps after its wait. A run past RESUME_WINDOW or whose flow went
# inactive is skipped instead of resumed, so a backlog never fires stale work.
class AutomationFlows::ResumeJob < ApplicationJob
  queue_as :default

  def perform(run)
    # Capture the scheduled time before the claim clears it, so the expiry check still sees it.
    scheduled_at = run.resume_at
    was_awaiting = run.awaiting_reply?
    return unless run.claim_resume!

    return skip(run, 'expired') if scheduled_at.present? && scheduled_at < AutomationFlowRun::RESUME_WINDOW.ago
    # A run parked on an ask timeout means the contact never answered; there is nothing to
    # resume into, so it is skipped rather than walked from the step after the ask.
    return skip(run, 'reply_timeout') if was_awaiting
    return skip(run, 'flow_inactive') unless run.automation_flow.active?
    return skip(run, 'subject_gone') if run.subject.nil?

    AutomationFlows::RunService.new(run: run).perform
  end

  private

  def skip(run, reason)
    run.update!(status: :skipped, skip_reason: reason)
  end
end
