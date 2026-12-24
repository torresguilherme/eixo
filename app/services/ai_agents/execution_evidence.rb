# Stores only bounded operational evidence for live requests. Documents
# removed from the live set while the model was working invalidate the reply.
class AiAgents::ExecutionEvidence
  def initialize(agent, context)
    @agent = agent
    @context = context
  end

  def origins
    @context.sources.values.filter_map(&:origin)
  end

  # The prices and conditions behind the answer (AiAgents::Commerce::Freshness).
  def commercial(result)
    AiAgents::Commerce::Evidence.of(result, @context)
  end

  def self.with_live_knowledge(account_id, origins)
    return yield if origins.blank?

    ids = origins.pluck(:source_id).uniq
    # Callers already hold the conversation and configuration locks. Take only
    # the consulted sources, in a stable order, and keep them locked until commit.
    expirations = AiKnowledgeSource.usable.where(account_id: account_id, id: ids).order(:id).lock('FOR SHARE').pluck(:expires_at)
    return unless expirations.size == ids.size && live_chunks?(account_id, origins.pluck(:chunk_id).uniq)

    deadline = expirations.compact.min
    return yield unless deadline
    return if deadline <= Time.current

    # A deadline can pass without a concurrent writer. Roll back the staged
    # writes if the clock crosses it while preparing the reply.
    AiKnowledgeSource.transaction(requires_new: true) do
      result = yield
      raise ActiveRecord::Rollback if deadline <= Time.current

      result
    end
  end

  def self.live_chunks?(account_id, chunks)
    AiKnowledgeChunk.where(account_id: account_id, id: chunks).without_open_conflicts(account_id).count == chunks.size
  end
  private_class_method :live_chunks?

  def for_result(result)
    diagnostics = AiAgents::LabDiagnostics.new(nil, @agent, @context, result).as_json
    evidence = diagnostics.slice(:retrieved_sources, :cited_sources, :memory_keys, :rules, :emoji_mode, :name_timing, :calculations,
                                 :prices, :conditions_version)
    evidence.merge(AiAgents::Knowledge::GapEvidence.new(result, @context).as_json)
  end
end
