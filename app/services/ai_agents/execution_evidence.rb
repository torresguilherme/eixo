# Stores only bounded operational evidence for live requests. Documents
# removed from the live set while the model was working invalidate the reply.
class AiAgents::ExecutionEvidence
  def initialize(agent, context)
    @agent = agent
    @context = context
  end

  def knowledge_live?
    origins = @context.sources.values.filter_map(&:origin)
    return true if origins.empty?

    ids = origins.pluck(:source_id).uniq
    account_id = @agent.account_id
    live = AiKnowledgeSource.live.where(account_id: account_id, id: ids).count == ids.size
    live && !AiKnowledgeConflict.open.exists?(account_id: account_id, ai_knowledge_chunk_id: origins.pluck(:chunk_id))
  end

  def for_result(result)
    diagnostics = AiAgents::LabDiagnostics.new(nil, @agent, @context, result).as_json
    evidence = diagnostics.slice(:retrieved_sources, :cited_sources, :memory_keys, :rules, :emoji_mode, :name_timing)
    evidence.merge(AiAgents::Knowledge::GapEvidence.new(result, @context).as_json)
  end
end
