class AutomationRules::ActionService < ActionService
  def initialize(rule, account, conversation)
    super(conversation)
    @rule = rule
    @account = account
    Current.executed_by = rule
  end

  def perform
    @rule.actions.each do |action|
      @conversation.reload
      action = action.with_indifferent_access
      begin
        send(action[:action_name], action[:action_params])
      rescue StandardError => e
        ChatwootExceptionTracker.new(e, account: @account).capture_exception
      end
    end
  ensure
    Current.reset
  end

  private

  # Turns a conversation into a lead: creates a deal in the chosen stage for the
  # conversation's contact and links the conversation to it. A contact that
  # already has an open deal in that pipeline keeps it (the conversation is
  # linked to it), so a rule on every new conversation does not pile up
  # duplicate leads.
  def create_deal(params)
    return unless @account.feature_enabled?('crm_pipeline')

    stage = @account.pipeline_stages.find_by(id: params[0])
    return if stage.nil?

    deal = open_deal_in(stage.pipeline) || new_deal_in(stage)
    return if deal.conversations.exists?(id: @conversation.id)

    CrmPipeline::Deals::AssociateConversationService.new(deal: deal, conversation_id: @conversation.id).perform
  end

  def open_deal_in(pipeline)
    return if @conversation.contact_id.nil?

    @account.deals.open.where(pipeline: pipeline, contact_id: @conversation.contact_id).order(:created_at).last
  end

  def new_deal_in(stage)
    contact = @conversation.contact
    CrmPipeline::Deals::CreateService.new(
      account: @account,
      params: {
        name: contact&.name.presence || I18n.t('automation.create_deal.default_name', display_id: @conversation.display_id),
        pipeline_id: stage.pipeline_id,
        pipeline_stage_id: stage.id,
        contact_id: contact&.id,
        assignee_id: @conversation.assignee_id,
        source: @conversation.inbox.name
      }
    ).perform
  end

  def create_task(params)
    title = params[0].to_s.strip
    return if title.blank?

    @account.crm_tasks.create!(
      title: title.truncate(255),
      conversation: @conversation,
      contact: @conversation.contact,
      assignee: @conversation.assignee,
      due_at: AutomationRules::DealActionService::TASK_DUE_IN.from_now
    )
  end

  def send_attachment(blob_ids)
    return if conversation_a_tweet?

    blobs = @rule.files.blobs.where(id: blob_ids)

    return if blobs.blank?

    params = { content: nil, private: false, attachments: blobs, content_attributes: { automation_rule_id: @rule.id } }
    Messages::MessageBuilder.new(nil, @conversation, params).perform
  end

  def send_webhook_event(webhook_url)
    payload = @conversation.webhook_data.merge(event: "automation_event.#{@rule.event_name}")
    WebhookJob.perform_later(webhook_url[0], payload)
  end

  def send_message(message)
    return if conversation_a_tweet?

    params = { content: message[0], private: false, content_attributes: { automation_rule_id: @rule.id } }
    Messages::MessageBuilder.new(nil, @conversation, params).perform
  end

  def send_whatsapp_template(params)
    template = params[0]
    # Templates belong to the inbox they were picked from; the rule may match conversations in other inboxes.
    return unless @conversation.inbox_id == template[:inbox_id]
    # Like campaigns, skip when a value renders blank (e.g. a contact without an email): WhatsApp rejects the template.
    return if blank_template_value?(template[:template_params][:processed_params], template_drops)

    message_params = {
      content: template[:content],
      private: false,
      content_attributes: { automation_rule_id: @rule.id },
      template_params: template[:template_params].merge(content_mode: 'raw_template')
    }
    Messages::MessageBuilder.new(nil, @conversation, message_params).perform
  end

  def blank_template_value?(value, drops)
    case value
    when Hash then value.values.any? { |item| blank_template_value?(item, drops) }
    when Array then value.any? { |item| blank_template_value?(item, drops) }
    when String then value.include?('{{') && Liquid::Template.parse(value).render(drops).blank?
    else false
    end
  end

  # The same variables Liquidable renders the template with when the message is created.
  def template_drops
    {
      'contact' => ContactDrop.new(@conversation.contact),
      'agent' => UserDrop.new(@conversation.assignee),
      'conversation' => ConversationDrop.new(@conversation),
      'inbox' => InboxDrop.new(@conversation.inbox),
      'account' => AccountDrop.new(@account)
    }
  end

  def add_private_note(message)
    return if conversation_a_tweet?

    params = { content: message[0], private: true, content_attributes: { automation_rule_id: @rule.id } }
    Messages::MessageBuilder.new(nil, @conversation.reload, params).perform
  end

  def send_email_to_team(params)
    teams = @account.teams.where(id: params[0][:team_ids])

    teams.each do |team|
      break unless @account.within_email_rate_limit?

      TeamNotifications::AutomationNotificationMailer.conversation_creation(@conversation, team, params[0][:message])&.deliver_now
      @account.increment_email_sent_count
    end
  end
end
