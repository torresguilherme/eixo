class Api::V1::Accounts::AiAgents::ScenariosController < Api::V1::Accounts::AiAgents::BaseController
  before_action :fetch_scenario, only: [:show, :update, :destroy, :run, :execution]
  rescue_from AiAgents::LabTurn::InvalidInput, with: :invalid_input
  rate_limit to: 8, within: 1.minute, by: -> { Current.account.id }, only: :run

  def index
    rows = scenarios.order(id: :desc).limit(AiLabScenario::MAX_PER_AGENT)
    render json: { payload: rows.as_json(only: %i[id name category description expectation updated_at]) }
  end

  def show
    executions = @scenario.executions.order(id: :desc).limit(AiLabExecution::HISTORY_LIMIT).pluck(:id, :created_at)
    render json: { payload: @scenario, executions: executions.map { |id, at| { id: id, created_at: at } } }
  end

  def execution
    render json: { payload: @scenario.executions.find(params[:execution_id]) }
  end

  def create
    @scenario = @ai_agent.with_lock do
      next if scenarios.count >= AiLabScenario::MAX_PER_AGENT

      scenarios.create!(scenario_params)
    end
    return invalid_input unless @scenario

    render json: { payload: @scenario }, status: :created
  end

  def update
    @scenario.update!(scenario_params)
    render json: { payload: @scenario }
  end

  def destroy
    @scenario.destroy!
    head :no_content
  end

  def run
    selection = params.require(:versions)
    raise AiAgents::LabTurn::InvalidInput unless selection.is_a?(Array) && selection.uniq.size == selection.size && selection.size.in?(1..2)

    chosen = selection.map { |identifier| resolve_version(identifier) }
    execution = AiAgents::ScenarioReplay.new(@scenario, chosen).perform
    render json: { payload: execution }, status: :created
  end

  private

  def resolve_version(identifier)
    return @ai_agent.versions.find_by!(status: identifier) if identifier.in?(%w[draft published])

    @ai_agent.versions.history.find(identifier)
  end

  def scenarios
    @ai_agent.lab_scenarios.where(account: Current.account)
  end

  def fetch_scenario
    @scenario = scenarios.find(params[:id])
  end

  def scenario_params
    params.require(:scenario).permit(:name, :category, :description, :expectation,
                                     script: [criteria: [], memory: {}, turns: [:message, { recordings: [] }]])
  end

  def invalid_input
    render_could_not_create_error(I18n.t('ai_agents.lab.invalid_input'))
  end
end
