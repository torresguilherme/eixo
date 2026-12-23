# Resumes a flow run that was parked on a wait step. It claims the run atomically before
# driving it, so the scheduled fast path and the periodic sweep cannot both resume the same
# run and replay the steps after its wait. A run past RESUME_WINDOW or whose flow went
# inactive is skipped instead of resumed, so a backlog never fires stale work.
class AutomationFlows::ResumeJob < ApplicationJob
  queue_as :default

  def perform(run)
    # A suspended account only pauses: the sweep picks the run up again after reactivation.
    return unless run.account.active?

    # Capture the scheduled time before the claim clears it, so the expiry check still sees it.
    scheduled_at = run.resume_at
    was_awaiting = run.awaiting_reply?
    return unless run.claim_resume!

    return skip(run, 'expired') if scheduled_at.present? && scheduled_at < AutomationFlowRun::RESUME_WINDOW.ago
    # A run parked on an ask timeout means the contact never answered; there is nothing to
    # resume into, so it is skipped rather than walked from the step after the ask.
    return skip(run, 'reply_timeout') if was_awaiting

    reason = ineligible_subject_reason(run)
    return skip(run, reason) if reason

    AutomationFlows::RunService.new(run: run).perform
  end

  private

  def ineligible_subject_reason(run)
    return 'flow_inactive' unless run.automation_flow.active?
    return 'subject_gone' if run.subject.nil?

    context = run.variables['_proposal_followup']
    return unless context || run.automation_flow.event_name == AutomationFlow::PROPOSAL_UNANSWERED

    'proposal_unavailable' unless context && proposal_waiting?(run, context)
  end

  def proposal_waiting?(run, context)
    return false unless run.automation_flow.event_name == AutomationFlow::PROPOSAL_UNANSWERED
    return false unless run.account.feature_enabled?('proposals') && run.account.feature_enabled?('crm_pipeline') && run.deal&.open?

    proposal = run.account.proposals.sent.find_by(id: context['id'], deal_id: run.deal_id, sent_at: context['sent_at'])
    proposal && !proposal.validity_elapsed?
  end

  def skip(run, reason)
    run.update!(status: :skipped, skip_reason: reason)
  end
end
