# Usage and processing limits of an AI agent. Each company may lower or raise
# them within CAPS (settings['limits']); defaults keep a small business safe
# from a runaway conversation or a provider bill surprise.
#
# Calls are counted from AiAgentRun over the last 24 hours, simulator tests
# included (they cost the same).
class AiAgents::Limits
  DEFAULTS = {
    'calls_per_conversation_per_day' => 60,
    'calls_per_account_per_day' => 1000,
    'max_input_tokens' => 8000,
    'max_output_tokens' => 1000,
    'max_regenerations' => 1,
    'max_attempts' => 2,
    'request_timeout' => 25,
    'processing_deadline' => 60,
    'loop_limit' => 2
  }.freeze
  CAPS = {
    'calls_per_conversation_per_day' => 1..500,
    'calls_per_account_per_day' => 1..20_000,
    'max_input_tokens' => 1500..32_000,
    'max_output_tokens' => 150..2000,
    'max_regenerations' => 0..2,
    'max_attempts' => 1..3,
    'request_timeout' => 5..60,
    'processing_deadline' => 15..120,
    'loop_limit' => 1..5
  }.freeze
  # Upper bound of provider calls one customer message can cause.
  WINDOW = 24.hours

  def initialize(agent)
    custom = (agent&.settings || {}).fetch('limits', {}) || {}
    @values = DEFAULTS.to_h do |key, default|
      value = custom[key].presence&.to_i || default
      [key, value.clamp(CAPS[key].min, CAPS[key].max)]
    end
  end

  DEFAULTS.each_key do |key|
    define_method(key) { @values[key] }
  end

  def calls_per_message
    max_attempts + max_regenerations
  end

  # nil when the agent may answer, else the reason it may not.
  def exceeded(account_id:, conversation_id: nil)
    account_calls, conversation_calls = usage(account_id, conversation_id)
    return 'limit_conversation' if conversation_id && conversation_calls >= calls_per_conversation_per_day
    return 'limit_account' if account_calls >= calls_per_account_per_day

    nil
  end

  # Calls in the last 24 hours, for the account and for one of its
  # conversations, in one query (index on account_id, created_at).
  def usage(account_id, conversation_id)
    conversation_sum = AiAgentRun.sanitize_sql_array(['COALESCE(SUM(calls_count) FILTER (WHERE conversation_id = ?), 0)',
                                                      conversation_id.to_i])
    AiAgentRun.where(account_id: account_id).since(WINDOW.ago)
              .pick(Arel.sql('COALESCE(SUM(calls_count), 0)'), Arel.sql(conversation_sum)).map(&:to_i)
  end

  def to_h
    @values.dup
  end
end
