# The AI agents of the account (one per inbox), the OpenAI key they run on
# (the company's own, kept in the OpenAI integration) and a preview to try an
# agent before turning it on.
class Api::V1::Accounts::AiAgentsController < Api::V1::Accounts::BaseController
  before_action -> { check_authorization(AiAgent) }
  before_action :fetch_ai_agent, only: [:update, :destroy]

  def index
    @ai_agents = Current.account.ai_agents.includes(:inbox).order(:id)
    @api_key_configured = AiAgents::ReplyService.api_key_for(Current.account).present?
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

    @result = AiAgents::ReplyService.new(agent: agent, history: preview_history).perform
  rescue AiAgents::ReplyService::MissingApiKeyError
    render_could_not_create_error(I18n.t('ai_agents.errors.missing_api_key'))
  rescue AiAgents::ReplyService::ReplyError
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

  private

  def fetch_ai_agent
    @ai_agent = Current.account.ai_agents.find(params[:id])
  end

  def permitted_params
    params.require(:ai_agent).permit(:inbox_id, :enabled, :name, :schedule, :business_description,
                                     :instructions, :handoff_message, :use_catalog)
  end

  def preview_history
    Array(params[:messages]).last(AiAgents::ReplyService::HISTORY_LIMIT).filter_map do |message|
      role = message[:role].to_s == 'assistant' ? 'assistant' : 'user'
      content = message[:content].to_s.strip.truncate(2000)
      { role: role, content: content } if content.present?
    end
  end
end
