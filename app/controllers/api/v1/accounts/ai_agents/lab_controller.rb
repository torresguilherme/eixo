class Api::V1::Accounts::AiAgents::LabController < Api::V1::Accounts::AiAgents::BaseController
  rescue_from AiAgents::LabTurn::InvalidInput, with: :invalid_input
  rescue_from AiAgents::Sandbox::MissingApiKeyError, with: :missing_provider
  rescue_from AiAgents::Sandbox::LimitError, with: :limit_reached
  rescue_from AiProviders::Completion::Error, with: :provider_failure

  rate_limit to: 30, within: 1.minute, by: -> { Current.account.id }, only: :create
  rate_limit to: 8, within: 1.minute, by: -> { Current.account.id }, only: :paid

  def create
    result = AiAgents::LabTurn.new(version: find_version, channel: channel, messages: history,
                                   memory: memory, recordings: simulation.fetch(:recordings, [])).perform
    render json: { payload: result }
  end

  def paid
    return render_could_not_create_error(I18n.t('ai_agents.lab.consent_required')) unless params[:confirm_credit_use] == true

    version = find_version
    runtime = AiAgents::Runtime.build(@ai_agent, channel: channel, config: version.config)
    messages = AiAgents::LabTurn.history(history)
    raise AiAgents::LabTurn::InvalidInput unless memory.values.all?(Hash) && memory.to_json.bytesize <= AiAgents::LabTurn::MEMORY_LIMIT

    result = AiAgents::Sandbox.new(agent: runtime, messages: messages, memory: memory, version: version).perform
    render json: { payload: result.except(:memory).merge(reply: AiAgents::Redactor.call(result[:reply], limit: nil), execution: 'provider') }
  end

  private

  def channel
    @ai_agent.channels.find(params[:channel_id]) if params[:channel_id].present?
  end

  def missing_provider
    render_could_not_create_error(I18n.t('ai_agents.errors.missing_api_key'))
  end

  def limit_reached
    render_could_not_create_error(I18n.t('ai_agents.usage.limit_reached'))
  end

  def provider_failure
    render_could_not_create_error(I18n.t('ai_agents.errors.reply_failed'))
  end

  def find_version
    case params.require(:version)
    when 'draft', 'published'
      @ai_agent.versions.find_by!(status: params[:version])
    else
      @ai_agent.versions.history.find(params[:version])
    end
  end

  def history
    entries = simulation[:messages]
    raise AiAgents::LabTurn::InvalidInput unless entries.is_a?(Array) && entries.all?(ActionController::Parameters)

    entries.map { |entry| entry.permit(:role, :content).to_h.symbolize_keys }
  end

  def memory
    value = simulation.fetch(:memory, ActionController::Parameters.new)
    raise AiAgents::LabTurn::InvalidInput unless value.is_a?(ActionController::Parameters)

    value.permit(facts: {}, state: {}).to_h
  end

  def simulation
    value = params.require(:simulation)
    raise AiAgents::LabTurn::InvalidInput unless value.is_a?(ActionController::Parameters)

    value
  end

  def invalid_input
    render_could_not_create_error(I18n.t('ai_agents.lab.invalid_input'))
  end
end
