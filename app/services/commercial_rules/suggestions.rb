# Keeps the suggestions in step with the company's texts. The same words are never suggested twice,
# even after being turned down; when a document changes, what is no longer in it is closed, and a
# condition in force that came from it is only marked for the company to look at again.
class CommercialRules::Suggestions
  MAX = 80

  def initialize(account)
    @account = account
  end

  def from_document(revision)
    source = revision.ai_knowledge_source
    chunks = revision.chunks.order(:position).to_a
    base = { 'type' => 'document', 'source_id' => source.id, 'title' => source.name }
    rows, passages = chunks.partition { |chunk| chunk.kind == 'row' }
    pieces = passages.map { |chunk| { text: chunk.data['text'], source: base.merge('page' => chunk.page).compact } }
    store(tables(rows, base) + reader.texts(pieces), "document:#{source.id}")
  end

  # What was typed in the agent: frequent questions, delivery and payment, instructions.
  def from_agent(agent)
    faq = agent.faq.map { |entry| { text: entry['answer'], source: { 'type' => 'faq', 'title' => entry['question'] } } }
    profile = agent.profile.map { |key, value| { text: value, source: { 'type' => 'profile', 'title' => key } } }
    typed = [agent.business_description, agent.instructions].map { |text| { text: text, source: { 'type' => 'instructions' } } }
    pieces = (faq + profile + typed).each { |piece| piece[:source]['agent_id'] = agent.id }
    store(reader.texts(pieces), "agent:#{agent.id}")
  end

  private

  def tables(rows, base)
    rows.group_by(&:sheet).filter_map do |sheet, lines|
      CommercialRules::TableReader.new(@account, lines).found(base.merge('sheet' => sheet, 'row' => lines.first.row_number).compact)
    end
  end

  def reader
    @reader ||= CommercialRules::Reader.new(@account)
  end

  def store(found, origin)
    created = 0
    CommercialRuleBook.for(@account).with_lock do
      prints = found.first(MAX).index_by { |entry| fingerprint(entry) }
      known = @account.commercial_rule_revisions.where(fingerprint: prints.keys).pluck(:fingerprint)
      prints.except(*known).each { |print, entry| create(entry, print, origin) && created += 1 }
      retire(origin, prints.keys)
    end
    created
  end

  def fingerprint(entry)
    where = entry.source.values_at('type', 'source_id', 'agent_id', 'sheet').compact.join(':')
    Digest::SHA256.hexdigest("#{where}|#{AiAgents::TextMatch.normalize(entry.text)}")
  end

  def create(entry, print, origin)
    rule = @account.commercial_rules.create!
    rule.revisions.create!(account: @account, number: 1, status: 'suggested', kind: entry.kind, name: entry.name, terms: entry.terms,
                           fingerprint: print, source: entry.source.merge('origin' => origin, 'text' => entry.text.truncate(1500)))
  end

  def retire(origin, prints)
    from = @account.commercial_rule_revisions.where(arel_origin.eq(origin))
    from.where(status: 'suggested').where.not(fingerprint: prints).find_each do |revision|
      revision.update!(status: 'rejected', closed_at: Time.current, source: revision.source.merge('rejected_as' => 'left_document'))
    end
    from.where.not(status: 'suggested').find_each do |revision|
      print = revision.fingerprint || first_print(revision)
      gone = print.present? && prints.exclude?(print)
      revision.update!(source: revision.source.merge('gone' => gone)) if gone != (revision.source['gone'] == true)
    end
  end

  # A later revision of the condition keeps the source, but the fingerprint stays in the first.
  def first_print(revision)
    revision.commercial_rule.revisions.where.not(fingerprint: nil).pick(:fingerprint)
  end

  def arel_origin
    Arel::Nodes::InfixOperation.new('->>', CommercialRuleRevision.arel_table[:source], Arel::Nodes.build_quoted('origin'))
  end
end
