# Runs the actions of a deal automation rule. Actions that talk to the customer
# (messages, notes) use the deal's most recent linked conversation, falling back
# to the contact's most recent one; without either they are skipped.
#
# Each action fails on its own: an error is reported and the next action runs.
class AutomationRules::DealActionService
  TASK_DUE_IN = 1.day

  def initialize(rule, deal)
    @rule = rule
    @deal = deal
    @account = deal.account
    Current.executed_by = rule
  end

  def perform
    @rule.actions.each do |action|
      action = action.with_indifferent_access
      @deal.reload
      begin
        send(action[:action_name], Array(action[:action_params]))
      rescue StandardError => e
        ChatwootExceptionTracker.new(e, account: @account).capture_exception
      end
    end
  ensure
    Current.reset
  end

  private

  def assign_agent(params)
    return @deal.update!(assignee: nil) if params[0].to_s == 'nil'

    agent = @account.users.find_by(id: params[0])
    @deal.update!(assignee: agent) if agent&.confirmed?
  end

  def add_label(labels)
    return if labels.blank? || @deal.contact.nil?

    @deal.contact.add_labels(labels)
  end

  def send_message(params)
    create_message(params[0], private: false)
  end

  def add_private_note(params)
    create_message(params[0], private: true)
  end

  def create_task(params)
    title = params[0].to_s.strip
    return if title.blank?

    @account.crm_tasks.create!(
      title: title.truncate(255),
      deal: @deal,
      contact: @deal.contact,
      assignee: @deal.assignee,
      due_at: TASK_DUE_IN.from_now
    )
  end

  # A closed deal stays where it is: moving it requires reopening it first.
  # The stage picker lists every pipeline's stages; a rule without a pipeline
  # condition reaches deals of other pipelines too, and those are left alone.
  def move_deal_stage(params)
    return unless @deal.open?
    return unless @deal.pipeline.pipeline_stages.exists?(id: params[0])

    CrmPipeline::Deals::MoveStageService.new(deal: @deal, stage_id: params[0]).perform
  end

  def send_webhook_event(params)
    return if params[0].blank?

    payload = @deal.webhook_data.merge(event: "automation_event.#{@rule.event_name}")
    WebhookJob.perform_later(params[0], payload)
  end

  def create_message(content, private:)
    return if content.blank?

    conversation = target_conversation
    return if conversation.nil?

    params = { content: content, private: private, content_attributes: { automation_rule_id: @rule.id } }
    Messages::MessageBuilder.new(nil, conversation, params).perform
  end

  def target_conversation
    @deal.conversations.order(last_activity_at: :desc).first ||
      @deal.contact&.conversations&.order(last_activity_at: :desc)&.first
  end
end
