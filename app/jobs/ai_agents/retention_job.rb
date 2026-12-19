class AiAgents::RetentionJob < ApplicationJob
  queue_as :low

  RUN_RETENTION = 90.days

  def perform
    earliest = AiUsagePeriod.month_at(1.month.ago)
    AiAgentRun.since(earliest).where(usage_reserved_at: ...AiAgents::MonthlyBudget::RESERVATION_TIMEOUT.ago).find_each do |run|
      AiAgents::MonthlyBudget.new(run).settle
    end
    AiReplySuggestion.where(created_at: ...AiReplySuggestion::LIFETIME.ago).in_batches(of: 250).delete_all
    purge_runs
    expire_memory
    AiKnowledgeGap.where(last_occurred_at: ...RUN_RETENTION.ago).in_batches(of: 250).delete_all
  end

  private

  def purge_runs
    AiAgentRun.where(created_at: ...RUN_RETENTION.ago).in_batches(of: 250) do |batch|
      AiAgentRun.transaction do
        AiAgentRunReview.where(ai_agent_run_id: batch.select(:id)).delete_all
        batch.delete_all
      end
    end
  end

  def expire_memory
    cutoff = AiAccountSetting::MEMORY_RETENTION_RANGE.min.days.ago
    scope = AiContactMemory.where(updated_at: ...cutoff).where.not(facts: {}).where(disabled: false)
    settings = AiAccountSetting.where.not(memory_retention_days: AiAccountSetting::DEFAULT_MEMORY_RETENTION)
    settings.find_each do |config|
      expire(scope.where(account_id: config.account_id), config.memory_retention_days)
      trim_states(AiConversationState.where(account_id: config.account_id), config.memory_retention_days)
    end
    expire_default_memory(scope, settings.select(:account_id))
  end

  def expire_default_memory(scope, exceptions)
    days = AiAccountSetting::DEFAULT_MEMORY_RETENTION
    trim_states(AiConversationState.where.not(account_id: exceptions), days)
    expire(scope.where.not(account_id: exceptions), days)
  end

  def trim_states(scope, days)
    scope.where(updated_at: ...days.days.ago).in_batches(of: 250).delete_all
  end

  def expire(scope, days)
    cutoff = days.days.ago
    scope.where(updated_at: ...cutoff).find_each do |record|
      record.with_lock do
        next if record.updated_at >= cutoff || record.facts.values.all? { |fact| fact['status'] == 'erased' }

        facts = record.facts.transform_values { { 'status' => 'erased', 'source' => 'retention' } }
        record.update!(facts: facts, history_after: Time.current)
        record.clear_derived_state!
      end
    end
  end
end
