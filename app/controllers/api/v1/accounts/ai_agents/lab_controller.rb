class Api::V1::Accounts::AiAgents::LabController < Api::V1::Accounts::AiAgents::BaseController
  rescue_from AiAgents::LabTurn::InvalidInput, with: :invalid_input

  rate_limit to: 30, within: 1.minute, by: -> { Current.account.id }, only: :create

  def create
    channel = @ai_agent.channels.find(params[:channel_id]) if params[:channel_id].present?
    result = AiAgents::LabTurn.new(version: find_version, channel: channel, messages: history,
                                   memory: memory, recordings: simulation.fetch(:recordings, [])).perform
    render json: { payload: result }
  end

  private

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
