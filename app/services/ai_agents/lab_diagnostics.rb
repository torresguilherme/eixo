# Operational evidence that can be displayed without the prompt or raw output.
class AiAgents::LabDiagnostics
  def initialize(version, agent, context, result)
    @version = version
    @agent = agent
    @context = context
    @result = result
  end

  def as_json
    usage = @result.usage
    {
      simulated: true, version_id: @version&.id, version_number: @version&.number, version_status: @version&.status,
      model: usage[:model], provider: usage[:provider], calls: usage[:calls], regenerations: usage[:regenerations],
      retries: usage[:calls] - usage[:regenerations] - 1,
      codes: @result.codes, retrieved_sources: retrieved_sources, cited_sources: cited_sources,
      memory_keys: @context.memory_keys, changed_facts: @result.changed_keys,
      rules: @agent.rules, emoji_mode: @agent.emoji_mode, name_timing: @agent.name_timing
    }.merge(AiAgents::Commerce::Evidence.of(@result, @context))
  end

  private

  def retrieved_sources
    @context.sources.values.select { |source| source.kind == 'document' }.map { |source| describe(source) }
  end

  def cited_sources
    @context.sources.values_at(*@result.accepted_source_ids).compact.reject { |source| source.kind == 'rules' }.map do |source|
      describe(source)
    end
  end

  def describe(source)
    { code: source.id, title: AiAgents::Redactor.call(source.title), kind: source.kind, origin: source.origin }.compact
  end
end
