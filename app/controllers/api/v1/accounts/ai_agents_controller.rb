class Api::V1::Accounts::AiAgentsController < Api::V1::Accounts::BaseController
  before_action -> { check_authorization(AiAgent) }
  before_action :fetch_ai_agent, only: [:update, :destroy, :publish]

  def index
    @ai_agents = Current.account.ai_agents.includes(channels: :inbox).order(:id)
    @api_key_configured = AiProviders::Config.for(Current.account)&.api_key.present?
    @provider = provider_payload
    @paused = AiAccountSetting.paused?(Current.account.id)
  end

  def create
    ActiveRecord::Base.transaction do
      @ai_agent = Current.account.ai_agents.create!(agent_params.merge(enabled: false))
      new_channels.each { |channel| @ai_agent.channels.create!(account: Current.account, **channel) }
      AiAgents::Versions.new(@ai_agent, user: Current.user).start_draft!
    end
  end

  def update
    attributes = permitted_params
    return render_could_not_create_error(I18n.t('ai_agents.transition.edit_draft')) if versioned_changes?(attributes)

    @ai_agent.with_lock do
      if ActiveModel::Type::Boolean.new.cast(attributes[:enabled]) && unpublished_agent?
        return render_could_not_create_error(I18n.t('ai_agents.transition.publish_first'))
      end

      update_live_settings(attributes)
    end
  end

  def publish
    AiAgents::Versions.new(@ai_agent, user: Current.user).publish!(note: params[:note].to_s.truncate(500), revision: params[:revision].to_s)
    CommercialRules::ScanJob.perform_later(Current.account)
    @ai_agent.reload
    render :update
  rescue AiAgents::Versions::NoDraftError
    render_could_not_create_error(I18n.t('ai_agents.errors.no_draft'))
  rescue AiAgents::Versions::StaleDraftError
    render json: { message: I18n.t('ai_agents.transition.stale_draft') }, status: :conflict
  end

  def destroy
    @ai_agent.destroy!
    head :ok
  end

  # Answers a sample conversation without sending anything to customers:
  # with unsaved settings (beta.15 screen), or with a saved agent's draft or
  # published version (ai_agent_id + version).
  def preview
    return render_could_not_create_error(I18n.t('ai_agents.lab.consent_required')) unless params[:confirm_credit_use] == true

    agent = preview_agent
    return if performed?

    @result = AiAgents::Sandbox.new(agent: agent, messages: preview_history, memory: preview_memory).perform
  rescue AiAgents::Sandbox::MissingApiKeyError
    render_could_not_create_error(I18n.t('ai_agents.errors.missing_api_key'))
  rescue AiAgents::Sandbox::LimitError
    render_could_not_create_error(I18n.t('ai_agents.reasons.limit_account'))
  rescue AiProviders::Completion::Error
    render_could_not_create_error(I18n.t('ai_agents.errors.reply_failed'))
  end

  # Saves the company's OpenAI key in the OpenAI integration. The integration
  # checks the key with OpenAI before saving it.
  def api_key
    hook = Current.account.hooks.find_or_initialize_by(app_id: 'openai')
    hook.assign_attributes(settings: { api_key: params.require(:api_key).to_s.strip }, status: 'enabled')
    hook.save!
    head :ok
  end

  # GET: the AI in use (never the key itself). PUT: choose provider, key and
  # model; the key is checked with the provider before it is saved.
  def provider
    return render(json: provider_payload) if request.get? || request.head?

    settings = provider_settings
    result = AiProviders::ModelsService.new(provider: settings[:provider], api_base: endpoint_for(settings),
                                            api_key: settings[:api_key]).perform
    return render_could_not_create_error(I18n.t("ai_agents.errors.provider_#{result[:status]}")) if %i[unauthorized unsafe].include?(result[:status])

    hook = Current.account.hooks.find_or_initialize_by(app_id: AiProviders::Config::APP_ID)
    hook.assign_attributes(settings: settings.compact_blank, status: 'enabled')
    hook.save!
    render json: provider_payload
  end

  # The models a provider offers, for the model picker. Uses the key being
  # typed, or the saved one when the provider did not change.
  def models
    settings = provider_settings(require_key: false)
    result = AiProviders::ModelsService.new(provider: settings[:provider], api_base: endpoint_for(settings),
                                            api_key: settings[:api_key]).perform
    render json: { status: result[:status], models: result[:models] }
  end

  private

  def versioned_changes?(attributes)
    attributes.slice(*AiAgents::Runtime::COLUMNS).present? || attributes.fetch(:settings, {}).except(:limits).present?
  end

  def update_live_settings(attributes)
    live = attributes.slice(:enabled, :schedule)
    limits = attributes.dig(:settings, :limits)
    live[:settings] = @ai_agent.settings.merge('limits' => limits.to_h) if limits
    @ai_agent.update!(live)
    @ai_agent.channels.each { |channel| channel.update!(schedule: @ai_agent.schedule) } if live.key?(:schedule)
  end

  def unpublished_agent?
    !@ai_agent.versions.exists?(status: 'published')
  end

  def provider_payload
    config = AiProviders::Config.for(Current.account)
    return { configured: false, providers: AiProviders::Catalog.as_json } if config.nil?

    { configured: true, provider: config.provider, api_base: config.custom? ? config.api_base : nil, model: config.model,
      key_hint: "…#{config.api_key.to_s.last(4)}", providers: AiProviders::Catalog.as_json }
  end

  def provider_settings(require_key: true)
    provider = params.require(:provider).to_s
    raise ActionController::BadRequest, 'unknown provider' unless AiProviders::Catalog.ids.include?(provider)

    key = params[:api_key].to_s.strip.presence || saved_key_for(provider)
    raise ActionController::ParameterMissing, :api_key if require_key && key.blank?

    { provider: provider, api_base: provider == 'custom' ? params[:api_base].to_s.strip : nil,
      api_key: key.to_s, model: params[:model].to_s.strip.presence }
  end

  # Changing only the model keeps the saved key (it is never sent back).
  def saved_key_for(provider)
    config = AiProviders::Config.for(Current.account)
    config&.api_key if config&.provider == provider
  end

  def endpoint_for(settings)
    settings[:api_base].presence || AiProviders::Catalog.fetch(settings[:provider])&.dig(:api_base)
  end

  def fetch_ai_agent
    @ai_agent = Current.account.ai_agents.find(params[:id])
  end

  def preview_agent
    return saved_preview_agent if params[:ai_agent_id].present?

    channel = AiAgentChannel.find_by(account_id: Current.account.id, inbox_id: permitted_params[:inbox_id])
    agent = unsaved_preview_agent(channel)
    return render_could_not_create_error(agent.errors.full_messages.join(', ')) unless agent.valid?

    AiAgents::Runtime.build(agent, channel: channel)
  end

  # The beta.15 screen tests what is typed, before saving.
  def unsaved_preview_agent(channel)
    agent = channel&.ai_agent || Current.account.ai_agents.new
    agent.assign_attributes(permitted_params.except(:inbox_id))
    agent.inbox = Current.account.inboxes.find_by(id: permitted_params[:inbox_id]) if channel.nil?
    agent
  end

  def saved_preview_agent
    agent = Current.account.ai_agents.find(params[:ai_agent_id])
    channel = agent.channels.find_by(inbox_id: params[:inbox_id]) if params[:inbox_id].present?
    config = agent.versions.find_by!(status: 'draft').config if params[:version] == 'draft'
    AiAgents::Runtime.build(agent, channel: channel, config: config)
  end

  def agent_params
    permitted_params.except(:inbox_id)
  end

  def new_channels
    return [{ inbox_id: permitted_params[:inbox_id], schedule: @ai_agent.schedule }] if permitted_params[:inbox_id].present?

    Array(params.dig(:ai_agent, :channels)).map do |channel|
      channel.permit(:inbox_id, :mode, :schedule).to_h.symbolize_keys
    end
  end

  def permitted_params
    params.require(:ai_agent).permit(:inbox_id, :enabled, :name, :schedule, :business_description,
                                     :instructions, :handoff_message, :use_catalog,
                                     settings: [:tone, :reply_length, :use_emojis, :emoji_mode, :name_timing, :business_type,
                                                { limits: AiAgents::Limits::DEFAULTS.keys },
                                                *AiAgent::PROFILE_FIELDS, { rules: [] }, { faq: %i[question answer] }])
  end

  # What the previous test answer returned as memory; only plain data is kept.
  def preview_memory
    memory = params[:memory]
    return {} if memory.blank?

    memory.permit!.to_h.slice('facts', 'state')
  end

  def preview_history
    Array(params[:messages]).last(AiAgents::Sandbox::HISTORY_LIMIT).filter_map do |message|
      role = message[:role].to_s == 'assistant' ? 'assistant' : 'user'
      content = message[:content].to_s.strip.truncate(2000)
      { role: role, content: content } if content.present?
    end
  end
end
