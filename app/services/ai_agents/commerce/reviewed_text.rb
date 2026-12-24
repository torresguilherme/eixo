# Sentences of the company's texts that a person already turned into a condition, or marked as out
# of date, leave the agent's reading: what counts now is what was confirmed, not the old wording.
class AiAgents::Commerce::ReviewedText
  def initialize(account)
    @revisions = account.commercial_rule_revisions.where.not(fingerprint: nil).where.not(status: 'suggested').to_a
                        .select { |revision| settled?(revision) }
  end

  def clean(text)
    @revisions.reduce(text.to_s) { |rest, revision| revision.source['table'] ? rest : without(rest, revision.source['text'].to_s) }
  end

  # The rows of a table that became a condition.
  def covers?(chunk)
    return false unless chunk.kind == 'row'

    @revisions.any? do |revision|
      revision.source['table'] && current?(revision) && revision.source['source_id'] == chunk.ai_knowledge_revision.ai_knowledge_source_id &&
        revision.source['sheet'] == chunk.sheet
    end
  end

  private

  def settled?(revision)
    revision.source['rejected_as'] == 'outdated' || revision.status.in?(%w[published archived disabled])
  end

  # A new table in the same document is only kept from the agent while the condition is in force.
  def current?(revision)
    revision.status == 'published' || revision.source['gone'] != true
  end

  def without(text, sentence)
    return text if sentence.blank?

    text.gsub(/#{sentence.split.map { |word| Regexp.escape(word) }.join('\s+')}/, ' ').strip
  end
end
