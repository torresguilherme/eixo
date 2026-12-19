# An explicit CRM identity merge is the only way to consolidate independent
# memories. Suppression takes precedence over everything learned earlier.
class AiAgents::ContactMemoryMerge
  def initialize(base, merged)
    @base = base
    @merged = merged
  end

  def perform
    rows = AiContactMemory.where(account_id: @base.account_id, contact_id: [@base.id, @merged.id]).order(:contact_id).lock.to_a
    source = rows.find { |row| row.contact_id == @merged.id }
    return unless source

    base = rows.find { |row| row.contact_id == @base.id } || AiContactMemory.for(@base)
    merge(base, source)
  end

  private

  def merge(base, source)
    facts = base.facts.merge(source.facts) { |_key, left, right| [left, right].max_by { |fact| precedence(fact) } }
    base.update!(facts: facts, disabled: base.disabled? || source.disabled?,
                 history_after: [base.history_after, source.history_after].compact.max)
    base.clear_derived_state!
    source.clear_derived_state!
  end

  def precedence(fact)
    status = { 'erased' => 4, 'invalid' => 3, 'confirmed' => 2, 'unconfirmed' => 1 }.fetch(fact['status'], 0)
    [status, fact['updated_at'].to_s]
  end
end
