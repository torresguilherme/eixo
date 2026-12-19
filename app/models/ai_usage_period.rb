class AiUsagePeriod < ApplicationRecord
  ACCOUNT_SCOPE = 0

  belongs_to :account

  def self.month_at(time = Time.current)
    time.utc.to_date.beginning_of_month
  end

  def self.for_scope(account_id, month, agent_scope)
    find_or_create_by!(account_id: account_id, month: month, agent_scope: agent_scope) do |period|
      period.totals = previous_usage(account_id, month, agent_scope)
    end
  end

  def self.previous_usage(account_id, month, agent_scope)
    table = AiAgentRun.arel_table
    range = month.to_time(:utc)...month.next_month.to_time(:utc)
    rows = AiAgentRun.where(account_id: account_id, usage_month: nil, created_at: range)
    rows = rows.where(ai_agent_id: agent_scope) unless agent_scope == ACCOUNT_SCOPE
    aggregates = %i[calls_count input_tokens output_tokens].map { |key| table[key].sum }
    calls, input, output, count = rows.where(table[:calls_count].gt(0)).pick(*aggregates, table[:id].count)
    { 'calls' => calls.to_i, 'tokens' => input.to_i + output.to_i, 'unpriced' => count.to_i }
  end
  private_class_method :previous_usage

  def amount(currency)
    totals.dig('amounts', currency).to_s.to_d
  end

  def apply!(usage, direction)
    updated = totals.deep_dup
    %w[calls tokens unpriced].each { |key| updated[key] = updated.fetch(key, 0) + (direction * usage.fetch(key, 0)) }
    if usage['currency']
      currency = usage.fetch('currency')
      updated['amounts'] ||= {}
      updated['amounts'][currency] = (amount(currency) + (direction * usage.fetch('amount').to_d)).to_s('F')
    end
    update!(totals: updated)
  end
end
