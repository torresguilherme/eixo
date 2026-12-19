class Api::V1::Accounts::AiAgents::RunsController < Api::V1::Accounts::AiAgents::BaseController
  before_action :fetch_run, only: [:show, :review]
  rescue_from AiAgents::ActivityQuery::InvalidFilter, with: :invalid_filter

  def index
    results = AiAgents::ActivityQuery.new(runs, params.permit(:before, :days, :inbox_id, :version_id, :provider, :status, :event)).page
    items = results.first(AiAgents::ActivityQuery::PAGE_SIZE)
    render json: { payload: items.map { |run| row(run) },
                   next_cursor: (items.last.id if results.size > items.size) }
  end

  def show
    reviews = @run.reviews.where(account: Current.account).order(updated_at: :desc).limit(20)
    render json: { payload: row(@run).merge(detail).merge(reviews: reviews.map { |review| review_payload(review) }) }
  end

  def review
    attributes = params.require(:review).permit(:rating, :note).to_h
    attributes[:note] = AiAgents::Redactor.call(attributes[:note]) if attributes[:note].present?
    review = @run.with_lock do
      entry = @run.reviews.find_or_initialize_by(account: Current.account, user: Current.user)
      entry.update!(attributes)
      entry
    end
    render json: { payload: review_payload(review) }
  end

  private

  def runs
    AiAgentRun.where(account: Current.account, ai_agent: @ai_agent, sandbox: false)
  end

  def fetch_run
    @run = runs.find(params[:id])
  end

  def row(run)
    run.as_json(only: %i[id created_at finished_at provider model status outcome_reason guard_codes regenerations calls_count]).merge(
      inbox_name: run.inbox&.name, version_number: run.ai_agent_version&.number
    )
  end

  def detail
    # Lookup stays within the account even for older runs with a missing conversation.
    conversation = Current.account.conversations.find_by(id: @run.conversation_id)
    {
      conversation_id: conversation&.display_id,
      attempts: @run.attempts, input_tokens: @run.input_tokens, output_tokens: @run.output_tokens,
      latency_ms: @run.latency_ms, evidence: @run.evidence
    }
  end

  def review_payload(review)
    review.as_json(only: %i[id user_id rating note updated_at])
  end

  def invalid_filter
    render_could_not_create_error(I18n.t('ai_agents.activity.invalid_filter'))
  end
end
