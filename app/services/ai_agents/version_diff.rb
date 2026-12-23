# What changed between two agent configurations, field by field, for the
# review before publishing and for comparing versions:
#
#   [{ field: 'name', before: 'Lia', after: 'Bia' },
#    { field: 'settings.tone', before: 'friendly', after: 'formal' },
#    { field: 'channels.12.handoff_message', before: nil, after: 'Já te passo...' }]
class AiAgents::VersionDiff
  def initialize(before, after)
    @before = before.to_h
    @after = after.to_h
  end

  def changes
    (columns + settings + channels + knowledge).reject { |change| change[:before] == change[:after] }
  end

  private

  def columns
    AiAgents::Runtime::COLUMNS.map { |key| change(key, @before[key], @after[key]) }
  end

  def settings
    before = @before['settings'].to_h
    after = @after['settings'].to_h
    (before.keys | after.keys).sort.map { |key| change("settings.#{key}", before[key], after[key]) }
  end

  def channels
    before = @before['channels'].to_h
    after = @after['channels'].to_h
    (before.keys | after.keys).sort.flat_map do |inbox_id|
      old = before[inbox_id].to_h
      new = after[inbox_id].to_h
      (old.keys | new.keys).sort.map { |key| change("channels.#{inbox_id}.#{key}", old[key], new[key]) }
    end
  end

  # The documents each version answers from, by name. Versions from before the
  # knowledge base pinned nothing and have nothing to compare.
  def knowledge
    return [] unless @after.key?('knowledge')

    [change('knowledge', sources_of(@before), sources_of(@after))]
  end

  # "Tabela de preços (2)" is the second edition of that document.
  def sources_of(config)
    ids = Array(config.dig('knowledge', 'revision_ids'))
    AiKnowledgeRevision.where(id: ids).includes(:ai_knowledge_source).map do |revision|
      name = revision.ai_knowledge_source.name
      revision.number > 1 ? "#{name} (#{revision.number})" : name
    end.sort
  end

  def change(field, before, after)
    { field: field, before: blank_to_nil(before), after: blank_to_nil(after) }
  end

  def blank_to_nil(value)
    return false if value == false

    value.presence
  end
end
