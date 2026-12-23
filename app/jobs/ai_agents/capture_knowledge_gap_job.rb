class AiAgents::CaptureKnowledgeGapJob < ApplicationJob
  queue_as :low

  def perform(run_id)
    run = AiAgentRun.find_by(id: run_id, status: %w[handed_off sent], sandbox: false)
    return unless run

    run.with_lock do
      return if run.ai_knowledge_gap_id || !run.ai_agent

      message = Message.find_by(account_id: run.account_id, conversation_id: run.conversation_id, id: run.trigger_message_id)
      return if message&.content.blank?

      capture(run, message.content)
    end
  end

  private

  def capture(run, question)
    normalized = AiKnowledgeChunk.normalize_for_search(question)
    return if normalized.blank?

    gap = find_gap(run, normalized)
    gap.with_lock do
      examples = ([run.id] + gap.example_run_ids).first(AiKnowledgeGap::EXAMPLE_LIMIT)
      gap.update!(occurrences: gap.occurrences + 1, last_occurred_at: [gap.last_occurred_at, run.created_at].max, example_run_ids: examples)
    end
    run.update!(ai_knowledge_gap_id: gap.id)
  end

  def find_gap(run, question)
    reason = run.evidence.fetch('gap_reason')

    # Exact normalized matches keep product variants apart. No copy of the
    # question is stored; examples link back to existing authorized runs.
    digest = OpenSSL::HMAC.hexdigest('SHA256', Rails.application.secret_key_base, "#{run.account_id}:#{question}")
    AiKnowledgeGap.create_or_find_by!(account_id: run.account_id, ai_agent_id: run.ai_agent_id, reason: reason, fingerprint: digest) do |record|
      record.last_occurred_at = run.created_at
      record.product_name = run.evidence['gap_product']
    end
  end
end
