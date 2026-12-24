# The customer context shared by automatic replies and team suggestions.
class AiAgents::LiveTurn
  attr_reader :context

  # attendance: tells whether the customer is back after a closing (AiAgents::Attendance).
  def initialize(agent, conversation, memory: AiAgents::ConversationMemory.new(conversation), attendance: nil)
    @agent = agent
    @memory = memory
    returned_from = attendance&.returned_from
    memory.state.start_over if returned_from
    history = AiAgents::ConversationHistory.new(conversation, cutoff: memory.history_after, previous: attendance&.previous).entries
    @context = AiAgents::ContextBuilder.new(agent: agent, history: history, facts: memory.facts,
                                            state: memory.state, profile: memory.profile, returned_from: returned_from).build
  end

  def perform(config, message_id:, usage_run:)
    ActiveRecord::Base.connection_pool.release_connection unless ActiveRecord::Base.connection.transaction_open?
    AiAgents::Pipeline.new(agent: @agent, config: config, context: context, facts: @memory.facts,
                           state: @memory.state, message_id: message_id, usage_run: usage_run,
                           continue: -> { still_enabled?(usage_run) }).perform
  end

  # calculated: the texts EIXO wrote; the lines of them left as they were need no other proof.
  def review(content, calculated: [])
    lines = calculated.flat_map { |text| text.split("\n") }
    content = content.lines.reject { |line| line.strip.in?(lines) }.join
    AiAgents::Guard.new(sources: context.sources, rule_lines: context.rule_lines, agent: @agent, facts: @memory.facts,
                        state: @memory.state, recent_replies: context.recent_replies, customer_text: context.customer_text)
                   .check(reply: content, claims: [], asks: [])
  end

  private

  def still_enabled?(run)
    paused_accounts = AiAccountSetting.where(account_id: run.account_id).where.not(paused_at: nil)
    AiAgentChannel.active.where(account_id: run.account_id, ai_agent_id: run.ai_agent_id, inbox_id: run.inbox_id,
                                mode: run.suggestion? ? 'suggest' : 'auto')
                  .where.not(account_id: paused_accounts.select(:account_id)).exists?
  end
end
