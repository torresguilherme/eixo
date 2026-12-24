class Api::V1::Accounts::Conversations::AiReplySuggestionsController < Api::V1::Accounts::Conversations::BaseController
  before_action :require_account_user
  rate_limit to: 8, within: 1.minute, by: -> { Current.user.id }, only: :create

  def index
    render json: payload
  end

  def create
    expected = params[:previous_id]
    return head :unprocessable_content unless expected.nil? || expected.is_a?(Integer)
    return head :conflict unless request_suggestion.enqueue(previous_id: expected)

    render json: payload
  end

  def approve
    content = params[:suggestion_content]
    return head :unprocessable_content if params.key?(:suggestion_content) && !valid_content?(content)

    review = AiAgents::SuggestionReview.new(selected, Current.user)
    respond_with_review(review.approve(content: content))
  end

  def discard
    respond_with_review(AiAgents::SuggestionReview.new(selected, Current.user).discard)
  end

  private

  def require_account_user
    head :unauthorized unless Current.user.is_a?(User) && Current.account_user
  end

  def valid_content?(content)
    content.is_a?(String) && content.strip.present? && content.length <= AiAgents::ResponseParser::REPLY_LIMIT
  end

  def request_suggestion
    @request_suggestion ||= AiAgents::SuggestionRequest.new(@conversation)
  end

  def selected
    AiReplySuggestion.where(account_id: Current.account.id, conversation_id: @conversation.id).find(params[:id])
  end

  def respond_with_review(status)
    AiAgents::SuggestionNotification.deliver(@conversation) if status.in?([:ok, :conflict])
    head status
  end

  def payload
    context = AiAgents::SuggestionContext.new(@conversation)
    return { available: false } unless context.eligible?

    latest = request_suggestion.current
    return { available: true } unless latest

    status = latest.active? && !context.current?(latest) ? 'stale' : latest.status
    status = 'stale' if latest.expired?
    run = latest.ai_agent_run
    { available: true, suggestion: { id: latest.id, status: status, content: (latest.content if status == 'ready'),
                                     sources: run.evidence['cited_sources'], calculations: run.evidence['calculations'],
                                     guard_codes: run.guard_codes, reason: run.outcome_reason } }
  end
end
