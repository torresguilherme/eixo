# The calculation as the customer reads it. Written by EIXO from the quote, so no amount goes
# through the model: what is owed line by line, a subtotal called a subtotal, or the one question
# that is missing.
class AiAgents::Commerce::Wording
  ASKABLE = %w[times quantity city period weekday payment subtotal].freeze

  # assumed: the quantity was worked out from what the customer said.
  def initialize(quote, situation, rules:, assumed: false)
    @quote = quote
    @situation = situation
    @rules = rules.index_by(&:id)
    @assumed = assumed
  end

  def text
    [date_line, *send(@quote.status)].compact_blank.join("\n")
  end

  def question?
    @quote.status == 'needs_customer'
  end

  private

  def say(key, **values)
    I18n.t("ai_agents.commerce.#{key}", **values)
  end

  def money(value)
    CommercialRules::Sentence.money(value)
  end

  def complete
    return [single] + closing if single?

    [*lines, *adjustments, say(@quote.without_delivery ? 'total_without_delivery' : 'total', value: money(@quote.total))] + closing
  end

  def closing
    [installments, *possibilities]
  end

  # "3 × Vaso: R$ 149,70": nothing else to show.
  def single?
    @quote.lines.one? && @quote.adjustments.empty?
  end

  def single
    text = line(@quote.lines.first)
    @quote.without_delivery ? "#{text} #{say('without_delivery')}" : text
  end

  def lines
    @quote.lines.map { |entry| line(entry) }
  end

  def line(entry)
    name = entry[:times] ? say('for_periods', name: entry[:name], periods: periods(entry)) : entry[:name]
    text = say(entry[:quantity] == 1 ? 'one' : 'line', count: number(entry[:quantity]), name: name, amount: money(entry[:amount]))
    text += " (#{say('minimum_charged', asked: number(entry[:asked]))})" if entry[:asked]
    @assumed ? say('considering', text: text) : text
  end

  def periods(entry)
    count = entry[:times]
    return say("periods.#{entry[:period]}", count: count) if count.is_a?(Integer)

    say("periods.#{entry[:period]}", count: 2).sub('2', number(count))
  end

  def number(value)
    value && CommercialRules::Sentence.number(value)
  end

  def adjustments
    @quote.adjustments.map do |entry|
      next say('free_delivery') if entry[:detail] == 'free'

      name = entry[:kind] == 'freight' ? say('delivery', city: @situation.city) : entry[:name]
      say(entry[:amount].start_with?('-') ? 'less' : 'plus', name: name, amount: money(entry[:amount].delete_prefix('-')))
    end
  end

  # What it is worth, so far, with the word that says it is not the total. A fee or delivery already
  # known is said too: left out, the customer would take the subtotal for everything there is.
  def so_far
    return [] if @quote.subtotal.nil?
    return [say('subtotal_one', line: single)] if single?

    [*lines, *adjustments.first(discounts), say('subtotal', value: money(@quote.subtotal)), *adjustments.drop(discounts)]
  end

  def discounts
    @quote.adjustments.count { |entry| entry[:kind].in?(%w[surcharge discount]) }
  end

  def subtotal
    [*so_far, *@quote.pending.map { |entry| pending(entry) }.uniq]
  end

  def needs_company
    @quote.pending.map { |entry| pending(entry) }.uniq
  end

  def pending(entry)
    say("pending.#{entry[:code]}", city: entry[:city], product: entry[:product], default: say('team'))
  end

  def conflict
    [say('team')]
  end

  def needs_customer
    [*so_far, question(@quote.missing.first)]
  end

  def question(entry)
    return entry[:label].sub(/[?.!\s]*\z/, '?') if entry[:label]

    say("ask.#{entry[:field]}")
  end

  def refused
    refusal = @quote.refusal
    value = refusal[:code].in?(%w[subtotal delivery_minimum]) ? money(refusal[:value]) : refusal[:value].tr('.', ',')
    [*(so_far if @quote.subtotal), say("refused.#{refusal[:code]}", value: value, city: refusal[:city], product: refusal[:product])]
  end

  def installments
    split = @quote.installments
    return if split.nil?
    return say('installments_refused', rule: brief(split[:name])) unless split[:allowed]
    return say('installments', count: split[:asked], value: money(split[:each])) if split[:first] == split[:each]

    say('installments_uneven', rest: split[:asked] - 1, first: money(split[:first]), value: money(split[:each]))
  end

  def brief(name)
    rule = @rules.values.find { |entry| entry.kind == 'installments' && entry.name == name }
    sentence(rule)
  end

  # A discount that depends on something not said is offered, never promised in the total.
  def possibilities
    @quote.possible.filter_map { |entry| @rules[entry[:rule_id]] }.map { |rule| say('possible', text: sentence(rule)) }
  end

  def sentence(rule)
    text = CommercialRules::Sentence.new(rule, brief: true).to_s.delete_suffix('.')
    "#{text[0].downcase}#{text[1..]}"
  end

  # The day the model understood ("sábado que vem"), whenever a condition depended on it.
  def date_line
    dates = @situation.dates
    return if dates.nil? || @quote.status.in?(%w[needs_company conflict])
    return unless @rules.values.any? { |rule| rule.conditions.any? { |condition| condition['field'].in?(%w[period weekday]) } }

    @situation.exact_date ? say('for_date', date: I18n.l(dates.first, format: '%d/%m/%Y')) : say('for_month', date: dates.first.strftime('%m/%Y'))
  end
end
