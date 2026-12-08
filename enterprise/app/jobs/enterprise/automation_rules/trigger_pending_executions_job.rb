# Deal (business-event) delayed executions live in their own table, so the shared sweep handles
# the conversation queue and this prepend adds a second, independently limited pass for deals.
# A separate limit keeps one queue's backlog from starving the other.
module Enterprise::AutomationRules::TriggerPendingExecutionsJob
  DEAL_DEFAULT_SWEEP_LIMIT = 1000
  FLOW_RUN_DEFAULT_SWEEP_LIMIT = 1000

  def perform
    super
    sweep_deals
    sweep_flow_runs
  end

  private

  def sweep_deals
    started_at = Time.current
    purged = DealAutomationPendingExecution.purge_terminal!

    rows = DealAutomationPendingExecution.sweepable.for_enabled_accounts
                                         .order(:due_at).limit(deal_sweep_limit).to_a
    rows.each { |row| AutomationRules::ProcessDealPendingExecutionJob.perform_later(row) }

    summary = { event: 'deals_completed', enqueued: rows.size, capped: rows.size >= deal_sweep_limit,
                purged: purged, abandoned: DealAutomationPendingExecution.abandoned.count,
                duration_ms: ((Time.current - started_at) * 1000).round }
    Rails.logger.info("[AutomationRules::TriggerPendingExecutionsJob] #{summary.to_json}")
  end

  # Salesbot flow runs park on a wait step and rely on a scheduled ResumeJob to continue. That
  # scheduled job is lost if the process restarts or the scheduled set is evicted, so this pass
  # re-enqueues any run whose resume time has passed. ResumeJob claims the run atomically, so a
  # run reached by both the scheduled job and this sweep resumes exactly once.
  def sweep_flow_runs
    started_at = Time.current
    purged = AutomationFlowRun.purge_terminal!

    rows = AutomationFlowRun.due.for_enabled_accounts.order(:resume_at)
                            .limit(flow_run_sweep_limit).to_a
    rows.each { |run| AutomationFlows::ResumeJob.perform_later(run) }

    summary = { event: 'flow_runs_completed', enqueued: rows.size, capped: rows.size >= flow_run_sweep_limit,
                purged: purged, duration_ms: ((Time.current - started_at) * 1000).round }
    Rails.logger.info("[AutomationRules::TriggerPendingExecutionsJob] #{summary.to_json}")
  end

  def deal_sweep_limit
    (InstallationConfig.find_by(name: 'DEAL_AUTOMATION_PENDING_EXECUTIONS_SWEEP_LIMIT')&.value || DEAL_DEFAULT_SWEEP_LIMIT).to_i
  end

  def flow_run_sweep_limit
    (InstallationConfig.find_by(name: 'AUTOMATION_FLOW_RUN_SWEEP_LIMIT')&.value || FLOW_RUN_DEFAULT_SWEEP_LIMIT).to_i
  end
end
