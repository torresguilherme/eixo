# The AI agents of the account (one per inbox), the OpenAI key they run on
# (the company's own, kept in the OpenAI integration) and a preview to try an
# agent before turning it on.
class Api::V1::Accounts::AiAgentsController < Api::V1::Accounts::BaseController
  before_action -> { check_authorization(AiAgent) }
  before_action :fetch_ai_agent, only: [:update, :destroy]

  def index
    @ai_agents = Current.account.ai_agents.includes(:inbox).order(:id)
    @api_key_configured = AiProviders::Config.for(Current.account)&.api_key.present?
    @provider = provider_payload
  end

  def create
    @ai_agent = Current.account.ai_agents.create!(permitted_params)
  end

  def update
    @ai_agent.update!(permitted_params.except(:inbox_id))
  end

  def destroy
    @ai_agent.destroy!
    head :ok
  end

  # Answers a sample conversation with unsaved settings, without sending
  # anything to customers.
  def preview
    agent = Current.account.ai_agents.find_or_initialize_by(inbox_id: permitted_params[:inbox_id])
    agent.assign_attributes(permitted_params.except(:inbox_id))
    return render_could_not_create_error(agent.errors.full_messages.join(', ')) unless agent.valid?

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
    return render(json: provider_payload) if request.get?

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
