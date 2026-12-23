class AutomationRuleListener < BaseListener
  def conversation_updated(event)
    process_conversation_event(event, 'conversation_updated')
  end

  def conversation_created(event)
    process_conversation_event(event, 'conversation_created')
  end

  def conversation_opened(event)
    process_conversation_event(event, 'conversation_opened')
  end

  def conversation_resolved(event)
    process_conversation_event(event, 'conversation_resolved')
  end

  def message_created(event)
    message = event.data[:message]

    return if ignore_message_created_event?(event)

    account = message.try(:account)
    changed_attributes = event.data[:changed_attributes]

    return unless rule_present?('message_created', account)

    rules = current_account_rules('message_created', account)

    rules.each do |rule|
      conditions_match = ::AutomationRules::ConditionsFilterService.new(rule, message.conversation,
                                                                        { message: message, changed_attributes: changed_attributes }).perform
      execute_rule(rule, account, message.conversation, message: message) if conditions_match.present?
    end
  end

  def deal_created(event)
    process_deal_event(event, 'deal_created')
  end

  def deal_stage_changed(event)
    process_deal_event(event, 'deal_stage_changed')
  end

  def deal_won(event)
    process_deal_event(event, 'deal_won')
  end

  def deal_lost(event)
    process_deal_event(event, 'deal_lost')
  end

  private

  # Changes made by a rule do not trigger rules again, so a rule that moves a
  # deal cannot loop on deal_stage_changed.
  def process_deal_event(event, event_name)
    return if performed_by_automation?(event)

    deal = event.data[:deal]
    account = deal.account
    return unless account.feature_enabled?('crm_pipeline')

    snapshot = deal_snapshot(event.data[:deal_stage_change])
    current_account_rules(event_name, account).each do |rule|
      next unless ::AutomationRules::DealConditionsService.new(rule, deal, snapshot: snapshot).perform

      ::AutomationRules::DealActionService.new(rule, deal).perform
    end
  end

  # The stage the deal entered with this event, which may differ from its
  # current stage if it moved again before the job ran.
  def deal_snapshot(stage_change)
    return if stage_change&.to_stage_id.blank?

    { 'pipeline_stage_id' => stage_change.to_stage_id }
  end

  def process_conversation_event(event, event_name)
    return if performed_by_automation?(event)

    auto_reply_skip_events = %w[conversation_created conversation_opened]
    return if auto_reply_skip_events.include?(event_name) && ignore_auto_reply_event?(event)

    conversation = event.data[:conversation]
    account = conversation.account
    changed_attributes = event.data[:changed_attributes]

    rules = conversation_rules(event_name, account)
    return if rules.blank?

    rules.each do |rule|
      conditions_match = ::AutomationRules::ConditionsFilterService.new(rule, conversation, { changed_attributes: changed_attributes }).perform
      execute_rule(rule, account, conversation) if conditions_match.present?
    end
  end

  # A delayed conversation rule reads as "the conversation has been in this status for N minutes",
  # so a conversation created in that status must arm it too. Creation never dispatches
  # CONVERSATION_UPDATED, and both paths key the episode on the same status_changed_at, so a later
  # update arming the same episode is deduped by the unique index.
  def conversation_rules(event_name, account)
    rules = current_account_rules(event_name, account)
    return rules unless event_name == 'conversation_created'

    rules + current_account_rules('conversation_updated', account).where.not(execution_delay: nil)
  end

  # Delayed rules record a pending execution instead of acting; the sweep re-checks and
  # runs them at due time. Flag off means no arming and no immediate fallback — a delayed
  # message silently becoming instant is worse than skipping.
  def execute_rule(rule, account, conversation, message: nil)
    if rule.execution_delay.present?
      return unless account.feature_enabled?('delayed_automations')

      AutomationRulePendingExecution.schedule(rule: rule, conversation: conversation, message: message)
    else
      ::AutomationRules::ActionService.new(rule, account, conversation).perform
    end
  end

  def rule_present?(event_name, account)
    return if account.blank?

    current_account_rules(event_name, account).any?
  end

  def current_account_rules(event_name, account)
    return AutomationRule.none unless account.active?

    AutomationRule.where(
      event_name: event_name,
      account_id: account.id,
      active: true
    )
  end

  def performed_by_automation?(event)
    performer = event.data[:performed_by]
    performer.instance_of?(AutomationRule) || performer.instance_of?(AutomationFlow)
  end

  def ignore_auto_reply_event?(event)
    conversation = event.data[:conversation]
    conversation.additional_attributes['auto_reply'].present?
  end

  def ignore_message_created_event?(event)
    message = event.data[:message]
    performed_by_automation?(event) || message.activity? || message.auto_reply_email?
  end
end
