# Executes the deal-targeted actions of an automation rule. It mirrors
# AutomationRules::ActionService but acts on a deal (the subject of a business
# event) instead of a conversation. Business logic is delegated to the existing
# CrmPipeline::Deals::*Service classes so automation shares the same guards and
# history recording as the UI.
class CrmPipeline::Deals::AutomationActionService
  pattr_initialize [:rule!, :account!, :deal!]

  def perform
    rule.actions.each { |action| perform_action(action) }
  ensure
    Current.reset
  end

  # Runs a single action with the same attribution and error handling a rule applies.
  # Extracted so a Salesbot flow step can reuse this service unchanged.
  def perform_action(action)
    # Mark the rule as the actor so the changes it makes to the deal are not
    # dispatched as new business events, which would trigger rules recursively.
    Current.executed_by = rule
    action = action.with_indifferent_access
    send(action[:action_name], action[:action_params])
  rescue StandardError => e
    ChatwootExceptionTracker.new(e, account: account).capture_exception
  end

  private

  def move_deal_stage(params)
    return if params.blank?

    CrmPipeline::Deals::MoveStageService.new(deal: deal, stage_id: params[0]).perform
  end

  def close_deal(params)
    status = params.present? ? params[0] : 'won'
    CrmPipeline::Deals::CloseService.new(deal: deal, status: status).perform
  end

  def assign_deal(params)
    return assign_next_in_round_robin if params.present? && params[0] == 'round_robin'

    assignee_id = params.present? && params[0] != 'nil' ? params[0] : nil
    assignee = assignee_id.present? ? account.users.find_by(id: assignee_id) : nil
    deal.update!(assignee: assignee)
  end

  # Hands the deal to the next agent of the inbox its conversation belongs to, reusing the
  # inbox round-robin queue. A deal with no linked conversation has no agent pool to rotate,
  # so it is left untouched rather than inventing a second rotation.
  def assign_next_in_round_robin
    return if conversation.blank?

    inbox = conversation.inbox
    allowed_ids = inbox.available_agents.pluck(:user_id).map(&:to_s)
    assignee = AutoAssignment::InboxRoundRobinService.new(inbox: inbox).available_agent(allowed_agent_ids: allowed_ids)
    return if assignee.blank?

    deal.update!(assignee: assignee)
  end

  # Creates a follow-up task for the deal. The rule builder sends the task title as a
  # plain string; a structured param (with notes, assignee and due-in-minutes) is also
  # accepted for callers that need it. The assignee defaults to the deal owner inside
  # the service, and an absent title falls back to a generic one.
  def create_task(params)
    return if params.blank?

    attributes = params.first.is_a?(Hash) ? params.first.with_indifferent_access : { title: params.first }
    CrmPipeline::Tasks::CreateService.new(
      account: account,
      deal: deal,
      title: attributes[:title].presence || I18n.t('crm_pipeline.tasks.default_title'),
      notes: attributes[:notes],
      assignee_id: attributes[:assignee_id],
      due_at: due_at_from(attributes[:due_in_minutes])
    ).perform
  end

  def due_at_from(due_in_minutes)
    return if due_in_minutes.blank?

    Time.current + due_in_minutes.to_i.minutes
  end

  # Conversation actions reachable from the deal's linked conversation, so a rule
  # can message the customer when a deal advances. The automation_rule_id is stamped
  # on the message so it is attributed to the rule and never re-triggers automations.
  def send_message(params)
    return if params.blank? || conversation.blank?

    build_message(content: params[0], private: false)
  end

  def add_private_note(params)
    return if params.blank? || conversation.blank?

    build_message(content: params[0], private: true)
  end

  def add_label(labels)
    return if labels.blank? || conversation.blank?

    conversation.add_labels(labels)
  end

  # Sends a webhook for a flow step. Mirrors AutomationRules::ActionService, which builds
  # the payload from the conversation; a deal may have no linked conversation, so the deal
  # itself is always attached and the conversation data is added when present.
  def send_webhook_event(webhook_url)
    return if webhook_url.blank?

    WebhookJob.perform_later(webhook_url[0], payload)
  end

  def payload
    return { event: "automation_event.#{rule.event_name}", deal: deal_payload } if conversation.blank?

    conversation.webhook_data.merge(event: "automation_event.#{rule.event_name}", deal: deal_payload)
  end

  def deal_payload
    {
      id: deal.id,
      name: deal.name,
      value: deal.value,
      currency: deal.currency,
      status: deal.status,
      pipeline_id: deal.pipeline_id,
      pipeline_stage_id: deal.pipeline_stage_id,
      custom_attributes: deal.custom_attributes
    }
  end

  def conversation
    @conversation ||= deal.conversations.first
  end

  def build_message(content:, private:)
    params = { content: content, private: private, content_attributes: { automation_rule_id: rule.id } }
    Messages::MessageBuilder.new(nil, conversation, params).perform
  end
end
