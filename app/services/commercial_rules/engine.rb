# Works out what an order costs from the catalog and the conditions the company published. The
# only calculator of EIXO for this: the agent and the simulator call the same method with the
# same input, and nothing here writes, charges or sends.
#
# price -> surcharges -> discounts -> subtotal -> fees -> freight -> minimums -> instalments
class CommercialRules::Engine
  def initialize(book, situation)
    @book = book
    @situation = situation
    @rules = book.rules
    @ledger = CommercialRules::Ledger.new
  end

  def quote
    @lines = @situation.items.map { |item| CommercialRules::Line.new(item, billed(item)) }
    CommercialRules::Pricing.new(@rules, @situation, @ledger).perform(@lines)
    @priced = @lines.all?(&:priced?) && @lines.any?
    @extras = priced_extras if @priced
    note_unreviewed
    build
  end

  private

  def priced_extras
    CommercialRules::Adjusting.new(@rules, @situation, @ledger).perform(@lines)
    @extra_rules = CommercialRules::Extras.new(@rules, @situation, @ledger)
    sum = @extra_rules.perform(@lines)
    order_minimum
    @total = subtotal + sum
    installments
    sum
  end

  def minimums
    @minimums ||= @rules.select { |rule| rule.kind == 'minimum' }
  end

  # "Mínimo de meio metro": less than it is charged as it, or not sold.
  def billed(item)
    rules = minimums.select { |rule| rule.terms['measure'] != 'subtotal' && rule.covers?(item.product) && applies?(rule, item) }
    rules.map { |rule| at_least(rule, item) }.max || item.quantity
  end

  def at_least(rule, item)
    number = rule.terms['measure'] == 'times' ? item.times : item.quantity
    minimum = rule.terms['value'].to_d
    return item.quantity if number.nil? || number >= minimum

    charged_as?(rule, minimum, item) ? minimum : item.quantity
  end

  # Not sold below it: the refusal is noted and the quantity stays.
  def charged_as?(rule, minimum, item)
    @ledger.note(rule, 'applied')
    return true if rule.terms['action'] == 'charge'

    @ledger.refusal ||= { code: rule.terms['measure'], value: minimum.to_s('F').delete_suffix('.0'), product: item.name, name: rule.name }
    false
  end

  def applies?(rule, item)
    answer = CommercialRules::ConditionCheck.new(rule, @situation, item: item).answer
    @ledger.note(rule, 'not_applied', answer.field) if answer.no?
    @ledger.ask(rule, answer.field) if answer.unknown?
    @ledger.company('crosses_period', name: rule.name) if answer.mixed?
    answer.yes?
  end

  def order_minimum
    minimums.select { |rule| rule.terms['measure'] == 'subtotal' }.each do |rule|
      lines = @lines.select { |line| rule.covers?(line.product) }
      reach(rule, lines.sum(&:net)) if lines.any? && applies?(rule, lines.first.item)
    end
  end

  def reach(rule, sum)
    minimum = rule.terms['value'].to_d
    return @ledger.note(rule, 'not_applied', 'reached') if sum >= minimum

    @ledger.note(rule, 'applied')
    @ledger.refusal ||= { code: 'subtotal', value: CommercialRules::Ledger.money(minimum), name: rule.name }
  end

  def subtotal
    @lines.sum(&:net)
  end

  def installments
    asked = @situation.installments.to_i
    return if asked < 2

    rules = @rules.select { |rule| rule.kind == 'installments' && in_force?(rule) }
    return @ledger.company('no_installments') if rules.empty?
    return @ledger.conflict('installments', rules) && nil if rules.many?

    @installments = split(rules.first, asked)
  end

  def in_force?(rule)
    CommercialRules::ConditionCheck.new(rule, @situation).answer.yes?
  end

  def split(rule, asked)
    limit, least, from = rule.terms.values_at('max', 'min_installment', 'min_total')
    each = (@total / asked).round(2, BigDecimal::ROUND_DOWN)
    allowed = asked <= limit.to_i && (least.blank? || each >= least.to_d) && (from.blank? || compare_total(rule, from.to_d))
    @ledger.note(rule, allowed ? 'applied' : 'not_applied', ('limit' unless allowed))
    { asked: asked, allowed: allowed, each: CommercialRules::Ledger.money(each),
      first: CommercialRules::Ledger.money(@total - (each * (asked - 1))), max: limit.to_i, name: rule.name }
  end

  def compare_total(rule, from)
    CommercialRules::Kinds.compare(@total, rule.terms['min_total_op'] || 'gte', from)
  end

  # A charge read in a document and not reviewed yet may be part of this order.
  def note_unreviewed
    found = @book.unreviewed.select do |rule|
      !rule.kind.in?(%w[installments]) && @lines.any? { |line| rule.covers?(line.product) }
    end
    @ledger.company('unreviewed', count: found.size) if found.any?
  end

  def build
    CommercialRules::Quote.new(
      status: status, lines: @lines.select(&:priced?).map(&:as_json), installments: @installments, trace: @ledger.trace.values,
      without_delivery: without_delivery?, book_version: @book.version, **sums, **@ledger.notes
    )
  end

  def sums
    return {} unless @priced

    { gross: money(@lines.sum(&:base)), subtotal: money(subtotal), total: (money(@total) if status == 'complete') }.compact
  end

  def money(value)
    CommercialRules::Ledger.money(value)
  end

  def without_delivery?
    @priced && @situation.delivery?.nil? && (@ledger.delivery_open || @extra_rules.freight_registered?)
  end

  def status
    return 'conflict' if @ledger.conflicts.any?
    return 'refused' if @ledger.refusal
    return @ledger.missing.any? ? 'needs_customer' : 'needs_company' unless @priced
    return 'needs_customer' if @ledger.missing.any?

    @ledger.pending.any? ? 'subtotal' : 'complete'
  end
end
