# Deal events are CRM-specific, handled by an Enterprise prepend on the shared
# listener. Deal rules fire immediately: the delayed-execution queue is keyed on
# conversation state, which a deal event does not carry, so a delay is rejected at
# validation time instead of being silently ignored.
module Enterprise::AutomationRuleListener
  def deal_created(event)
    process_deal_event(event, 'deal_created')
    score_deal(event)
  end

  def deal_stage_changed(event)
    process_deal_event(event, 'deal_stage_changed')
    score_deal(event)
  end

  def deal_closed(event)
    process_deal_event(event, 'deal_closed')
    score_deal(event)
  end

  # Value and expected-close-date edits do not map to an automation event, but they do change
  # how promising a deal is, so they refresh the lead score.
  def deal_updated(event)
    score_deal(event)
  end

  private

  # Refreshes the deal's lead score asynchronously. Gated by the CRM pipeline feature, the same
  # gate the rest of the CRM uses; the job itself enforces the scoring window.
  def score_deal(event)
    deal = event.data[:deal]
    return if deal.account.blank?
    return unless deal.account.feature_enabled?('crm_pipeline')

    CrmPipeline::Deals::LeadScoringJob.perform_later(deal.id)
  end

  def process_deal_event(event, event_name)
    return if performed_by_automation?(event)

    deal = event.data[:deal]
    account = deal.account
    return if account.blank?

    start_salesbot_flows(event_name, account, deal)

    rules = current_account_rules(event_name, account)
    return if rules.blank?

    rules.each do |rule|
      conditions_match = CrmPipeline::Deals::AutomationConditionService.new(rule: rule, deal: deal).perform
      execute_deal_rule(rule, account, deal) if conditions_match
    end
  end

  # Salesbot flows bound to the same deal event run alongside the flat rules. The deal is
  # the subject, so deal-action steps resolve against it.
  def start_salesbot_flows(event_name, account, deal)
    return unless account.feature_enabled?('crm_pipeline')

    AutomationFlows::TriggerService.new(account: account, event_name: event_name, deal: deal).perform
  end

  # Deal actions run against the deal itself (not a conversation), so the service
  # takes the deal as its subject. See CrmPipeline::Deals::AutomationActionService.
  # A delayed rule records a pending execution instead of acting; the sweep re-checks
  # and runs it at due time. Flag off means no arming and no immediate fallback, so a
  # delayed action never silently becomes instant.
  def execute_deal_rule(rule, account, deal)
    if rule.execution_delay.present?
      return unless account.feature_enabled?('delayed_automations')

      DealAutomationPendingExecution.schedule(rule: rule, deal: deal, event: rule.event_name)
    else
      ::CrmPipeline::Deals::AutomationActionService.new(rule: rule, account: account, deal: deal).perform
    end
  end
end
