class Api::V1::Accounts::AiAgents::GapsController < Api::V1::Accounts::AiAgents::BaseController
  PAGE_SIZE = 25
  ExistingFaq = Class.new(StandardError)
  rescue_from ExistingFaq, with: :faq_exists
  before_action :fetch_gap, only: [:show, :update]

  def index
    cursor = Integer(params[:before].to_s, exception: false)
    scope = cursor ? gaps.where(id: ...cursor) : gaps
    rows = scope.order(id: :desc).limit(PAGE_SIZE + 1).to_a
    page = rows.first(PAGE_SIZE)
    render json: { payload: page.map { |gap| row(gap) }, next_cursor: (page.last.id if rows.size > page.size) }
  end

  def show
    render json: { payload: row(@gap).merge(examples: examples, faq_question: @gap.faq_question) }
  end

  def update
    values = params.require(:faq).permit(:question, :answer)
    question = values[:question].to_s.strip
    answer = values[:answer].to_s.strip
    return render_could_not_create_error(I18n.t('ai_agents.gaps.invalid_faq')) if question.blank? || answer.blank?

    save_faq(question, answer)
    render json: { payload: row(@gap) }
  end

  private

  def examples
    runs = AiAgentRun.where(account: Current.account, ai_agent: @ai_agent, id: @gap.example_run_ids).includes(:conversation)
    triggers = Message.where(account: Current.account, id: runs.map(&:trigger_message_id)).index_by(&:id)
    runs.filter_map do |run|
      conversation = run.conversation
      next unless conversation&.account_id == Current.account.id

      { id: run.id, conversation_id: conversation.display_id, created_at: run.created_at,
        question: AiAgents::Knowledge::GapQuestion.call(triggers[run.trigger_message_id]&.content) }
    end
  end

  def save_faq(question, answer)
    @gap.with_lock do
      versions.edit! do |config|
        entries = Array(config.dig('settings', 'faq'))
        raise ExistingFaq if entries.any? { |entry| entry['question'].casecmp?(question) } && !@gap.faq_question.to_s.casecmp?(question)

        faq = entries.reject { |entry| entry['question'].casecmp?(question) }
        { 'settings' => { 'faq' => faq + [{ 'question' => question, 'answer' => answer }] } }
      end
      @gap.update!(faq_question: question, faq_answer_fingerprint: Digest::SHA256.hexdigest(answer))
    end
  end

  def faq_exists
    render_could_not_create_error(I18n.t('ai_agents.gaps.existing_faq'))
  end

  def gaps
    @ai_agent.knowledge_gaps.where(account: Current.account)
  end

  def fetch_gap
    @gap = gaps.find(params[:id])
  end

  def row(gap)
    @published_config ||= versions.published&.config || {}
    @draft_config ||= versions.draft&.config || {}
    gap.as_json(only: %i[id reason occurrences last_occurred_at product_name]).merge(status: gap.knowledge_status(@published_config, @draft_config))
  end
end
