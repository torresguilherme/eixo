# What a calculation notes down as it goes: what was added, what is missing and why each condition
# counted or not. Kept apart so every step explains itself in the same way.
class CommercialRules::Ledger
  attr_reader :adjustments, :missing, :pending, :possible, :optional, :conflicts, :trace
  attr_accessor :refusal, :delivery_open

  def initialize
    @adjustments = []
    @missing = []
    @pending = []
    @possible = []
    @optional = []
    @conflicts = []
    @trace = {}
  end

  def self.money(value)
    format('%.2f', value.to_d.round(2))
  end

  # A condition that counted, for so much. product: the line it was for.
  def apply(rule, amount, product: nil, detail: nil)
    adjustments << { kind: rule.kind, rule_id: rule.id, name: rule.name, amount: self.class.money(amount), product: product, detail: detail }.compact
    note(rule, 'applied')
  end

  def note(rule, outcome, reason = nil)
    known = trace[rule.id]
    return if known && (known[:outcome] == 'applied' || outcome == 'not_applied')

    trace[rule.id] = { rule_id: rule.id, revision_id: rule.revision_id, name: rule.name, kind: rule.kind, status: rule.status,
                       outcome: outcome, reason: reason }.compact
  end

  # The customer has to say it. blocks: the piece that waits for the answer (price or extra).
  def ask(rule, field, blocks: 'extra')
    entry = { field: field, blocks: blocks, **question_of(rule, field) }
    missing << entry if missing.exclude?(entry)
    note(rule, 'unknown', field) if rule
    nil
  end

  # What the calculation could not settle, for the quote.
  def notes
    { adjustments: adjustments, missing: missing, pending: pending, possible: possible.uniq, optional: optional, refusal: refusal,
      conflicts: conflicts }
  end

  # The company has to say it.
  def company(code, **details)
    entry = { code: code, **details }
    pending << entry if pending.exclude?(entry)
    nil
  end

  def maybe(rule, field)
    possible << { rule_id: rule.id, name: rule.name, kind: rule.kind, reason: field }
    note(rule, 'unknown', field)
  end

  def offer(rule)
    optional << { rule_id: rule.id, name: rule.name, amount: rule.terms['amount'], per: rule.terms['per'] }
    note(rule, 'optional')
  end

  def conflict(code, rules)
    conflicts << { code: code, rules: rules.map { |rule| { rule_id: rule.id, name: rule.name } } }
    rules.each { |rule| note(rule, 'conflict', code) }
  end

  private

  def question_of(rule, field)
    return {} if rule.nil? || field != 'question'

    { rule_id: rule.id, label: rule.conditions.find { |condition| condition['field'] == 'question' }['label'] }
  end
end
