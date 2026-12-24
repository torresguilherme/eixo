# Tells an answer to the customer from something the company started, and a person from a machine.
class Outreach::Classification
  # EIXO's own definition of "still talking": the customer wrote in the last 24 hours.
  REPLY_WINDOW = 24.hours

  ORIGIN_BY_SENDER = { 'User' => 'agent', 'AgentBot' => 'integration', 'Captain::Assistant' => 'ai_agent' }.freeze

  def initialize(message, preference)
    @message = message
    @preference = preference
  end

  def automated?
    !@message.sender.is_a?(User) || campaign? || rule_id.present? || flow_id.present? ||
      @message.additional_attributes.to_h['via_api'].present?
  end

  def proactive?
    return @proactive if defined?(@proactive)

    @proactive = campaign? || started_by_deal? || !customer_wrote?
  end

  def campaign?
    @message.additional_attributes.to_h['campaign_id'].present?
  end

  # Who is behind the message, for the counts of the channel.
  def origin
    return 'survey' if @message.content_type == 'input_csat'
    return 'campaign' if campaign?

    origin_by_attributes || ORIGIN_BY_SENDER.fetch(@message.sender_type, 'automation')
  end

  private

  def attributes
    @attributes ||= @message.content_attributes.to_h.with_indifferent_access
  end

  def origin_by_attributes
    return 'salesbot' if flow_id.present?
    return 'automation' if rule_id.present?
    return 'integration' if @message.additional_attributes.to_h['via_api'].present?

    'ai_agent' if attributes[:ai_agent_id].present? && @message.sender_type.nil?
  end

  def rule_id = attributes[:automation_rule_id]
  def flow_id = attributes[:automation_flow_id]

  # A deal that moved is the company's initiative, even while the customer is talking. A flow that
  # already got an answer from the customer has become a conversation.
  def started_by_deal?
    return AutomationRule::DEAL_EVENTS.include?(AutomationRule.where(id: rule_id).pick(:event_name)) if rule_id
    return false unless flow_id && AutomationFlow::DEAL_EVENTS.include?(AutomationFlow.where(id: flow_id).pick(:event_name))

    run = AutomationFlowRun.where(automation_flow_id: flow_id, conversation_id: @message.conversation_id).order(:id).last
    run.nil? || !customer_wrote?(since: run.created_at)
  end

  # For automations, the message that asked to stop does not reopen the conversation: only a later one does.
  def customer_wrote?(since: nil)
    limits = [REPLY_WINDOW.ago, since]
    limits << @preference.refused_at if automated? && @preference.refuses_marketing?
    Message.incoming.where(inbox_id: @message.inbox_id, sender: @message.conversation.contact)
           .exists?(['created_at > ?', limits.compact.max])
  end
end
