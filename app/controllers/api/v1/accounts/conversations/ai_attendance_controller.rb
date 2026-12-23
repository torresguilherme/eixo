# Who answers this conversation, the AI agent or the team, and the team's say in it.
class Api::V1::Accounts::Conversations::AiAttendanceController < Api::V1::Accounts::Conversations::BaseController
  ACTIONS = { 'team' => :take_over, 'agent' => :give_back, 'off' => :turn_off }.freeze

  before_action :require_team_member
  before_action :load_channel

  def show
    render json: payload
  end

  def update
    action = ACTIONS[params[:state]]
    return head :unprocessable_content unless action
    return head :not_found unless @channel

    change(action)
    render json: payload
  end

  private

  def require_team_member
    head :unauthorized unless Current.user.is_a?(User) && Current.account_user
  end

  def load_channel
    @channel = AiAgentChannel.active.includes(:ai_agent).find_by(account_id: Current.account.id, inbox_id: @conversation.inbox_id, mode: 'auto')
  end

  # Under the lock the agent takes for its final check, so an answer being written when
  # the person takes over is dropped. A repeated click changes nothing.
  def change(action)
    changed = AiAgents::ConversationLock.with(@conversation) do
      next false if attendance.state == params[:state]

      attendance.public_send(action)
      @conversation.save!
    end
    return unless changed

    AutomationFlowRun.stop_for_person!(@conversation) if action == :take_over
    record_activity
  end

  def record_activity
    content = I18n.t("ai_agents.attendance.#{params[:state]}", user: Current.user.name, agent: @channel.ai_agent.name,
                                                               locale: Current.account.locale.presence || I18n.default_locale)
    Conversations::ActivityMessageJob.perform_later(@conversation, account_id: @conversation.account_id, inbox_id: @conversation.inbox_id,
                                                                   message_type: :activity, content: content)
  end

  def attendance
    AiAgents::Attendance.new(@conversation, resume: @channel.ai_agent.resume_after_close?)
  end

  def payload
    return { available: false } unless @channel

    { available: true, state: attendance.state, agent_name: @channel.ai_agent.name,
      resume_after_close: @channel.ai_agent.resume_after_close?, answering: @channel.answering_now? }
  end
end
