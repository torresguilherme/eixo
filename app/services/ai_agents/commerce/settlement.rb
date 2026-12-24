# Works out the calculations of one answer and puts the results in its text. What comes out:
# the reply with the amounts written by EIXO, the amounts the reply may state (for the guard),
# and why something was not calculated (for the second draft).
class AiAgents::Commerce::Settlement
  # Whether a mark is left in the text, which no customer may read.
  def self.unfilled?(text)
    text.to_s.match?(AiAgents::Commerce::Marks::REFERENCE)
  end

  CONTRADICTED = 'o texto contradiz a conta: diz grátis algo que ela cobra, ou dá o valor de vários como se fosse o de cada um'.freeze

  attr_reader :quotes

  # last_reply: the agent's own last message, which the reply may take back.
  def initialize(requests, values:, kase:, reply:, last_reply: '')
    @values = values
    @case = kase
    @last_reply = last_reply
    @reply = reply.to_s.gsub(AiAgents::Commerce::Marks::COPIED, '')
    @conditions = AiAgents::Commerce::Conditions.new(values: values, kase: kase, reply: @reply)
    @charges = AiAgents::Commerce::Charges.new(values: values, kase: kase, conditions: @conditions)
    @quotes = {}
    @marks = AiAgents::Commerce::Marks.new(@quotes, values)
    requests.each { |request| @quotes[request[:id]] = complete(quote(request), requests) }
    recover if requests.empty? || verified.any?
    check_asked
  end

  # The text of the model with the results in it, and what it left out (AiAgents::Commerce::Closing).
  def reply
    [fill(@reply), closing].compact_blank.join(' ')
  end

  def fill(text)
    @marks.fill(text)
  end

  def verified
    @quotes.values.select(&:ok?)
  end

  # Amounts EIXO worked out: totals, their parts, and the difference between two of them.
  def computed
    totals = verified.map(&:total)
    (totals + verified.flat_map(&:parts) + replaced + totals.combination(2).flat_map { |a, b| [(a - b).abs, a + b] } + @marks.parts).uniq
  end

  # "5 diárias dariam R$ 375,00, então vale a semana".
  def replaced
    verified.filter_map(&:instead_of).flat_map { |quote| quote.lines.map(&:gross) }
  end

  def values_used
    verified.flat_map(&:values).uniq
  end

  # What was charged, in the words of each line.
  def items
    verified.flat_map(&:lines).map(&:item)
  end

  # The text a value of the company was read from.
  def source_of(code)
    @values[code]&.source&.id
  end

  # [[:money, 7], [:percent, 10]]: already checked against the customer's case.
  def settled
    (values_used + verified.flat_map { |quote| Array(quote.pending) }).map(&:fact).uniq
  end

  # Amounts the reply may state, or none when nothing was calculated.
  def proven
    computed + values_used.reject(&:percent?).map(&:amount)
  end

  # How many of what and for how long, in the calculations that hold.
  def counts
    numbers = verified.flat_map(&:lines).flat_map { |line| [line.quantity, line.times] }
    (numbers.any? ? [*numbers, @case.days] : numbers).compact.uniq
  end

  # The customer asked for a total and the answer has no calculation at all.
  def owed?
    @quotes.empty? && AiAgents::Commerce::Need.new(values: @values, kase: @case).calculation?
  end

  def discounted?
    values_used.any? { |value| value.kind == :off }
  end

  def codes(text)
    own = verified.any? ? 'altered_total' : 'uncalculated_total'
    { 'calculation_refused' => states_refused?(text), own => bypass.unproven(text).any? || contradicted?(text),
      'wrong_context' => out_of_date(text).any? || calendar.misplaces_a_season?(text) }
      .compact_blank.keys | (bypass.price_as_total(text).any? ? ['uncalculated_total'] : [])
  end

  def contradicted?(text)
    AiAgents::Commerce::Contradictions.new(verified).any?(text)
  end

  # In words, for the model's second draft.
  def notes
    late = out_of_date(@reply).map { |value| "o valor de #{value.line.truncate(240).to_json} não é o do período do cliente" }
    (refusals + late + bypass_notes + (contradicted?(reply) ? [CONTRADICTED] : []) + season_notes).uniq.first(4)
  end

  # What to ask the customer, when that is all that is missing.
  def missing
    problems = @quotes.values.flat_map(&:problems)
    problems.map(&:reason).uniq if problems.any? && problems.all? { |problem| problem.kind == :unsure }
  end

  private

  def quote(request)
    asked = AiAgents::Commerce::Quote.new(request, values: @values, kase: @case, conditions: @conditions, earlier: @quotes)
    changed = AiAgents::Commerce::Correction.new(@values, @reply).apply(request, asked) unless asked.ok?
    return asked if changed.nil?

    corrected = AiAgents::Commerce::Quote.new(changed, values: @values, kase: @case, conditions: @conditions, earlier: @quotes)
    corrected.instead_of = asked
    corrected.ok? ? corrected : asked
  end

  def refusals
    @quotes.values.reject(&:ok?).flat_map do |quote|
      quote.problems.map do |problem|
        text = problem.kind == :unsure ? "falta saber (#{problem.reason}) para usar esse valor" : problem.reason
        "#{quote.id}: #{text}#{" — a empresa escreveu: #{problem.written.to_s.truncate(240).to_json}" if problem.written.present?}"
      end
    end
  end

  # What the company charges in this case and the model left out.
  def complete(quote, requests = [])
    shown = requests.select { |other| other[:id] != quote.id && @reply.match?(/\{\s*#{other[:id]}\b/i) }
    used = shown.flat_map { |other| other[:lines].flat_map { |line| [line[:value], *line[:adjust]] } }.filter_map { |code| @values[code] }
    review = AiAgents::Commerce::Completeness.new(quote, values: @values, charges: @charges, reply: @reply, used: used)
    quote.pending = review.pending
    quote.refuse(review.problems)
    quote
  end

  # Totals the model wrote by itself, when the company's values and the customer's numbers give them.
  def recover
    finder = AiAgents::Commerce::Recovery.new(values: @values, kase: @case, reply: @reply) do |lines|
      complete(quote({ id: "r#{@quotes.size + 1}", lines: lines }))
    end
    bypass.unproven(@reply).max(3).each do |amount|
      next if amounts_in(computed, amount)

      found = finder.find(amount)
      next if found.nil?

      found.recovered = true
      @quotes[found.id] = found
    end
  end

  def check_asked
    asked = AiAgents::Commerce::Checks::Asked.new(@values, @case, @reply, last_reply: @last_reply)
    lines = @quotes.values.flat_map(&:lines)
    @quotes.each_value do |quote|
      quote.refuse(quote.lines.reject(&:added).flat_map { |line| asked.problems(line, lines) }.uniq) if quote.ok? && quote.goods?
    end
  end

  def season_notes
    calendar.misplaces_a_season?(@reply) ? ['o texto chama de temporada um mês que não é da temporada escrita pela empresa'] : []
  end

  def closing
    AiAgents::Commerce::Closing.new(fill(@reply), verified: verified, marks: @marks, kase: @case).text
  end

  def calendar
    @calendar ||= AiAgents::Commerce::Calendar.new(@values.texts)
  end

  def bypass
    AiAgents::Commerce::Bypass.new(values: @values, kase: @case, written: written_amounts, proven: proven, last_reply: @last_reply)
  end

  def bypass_notes
    unproven = bypass.unproven(@reply) + bypass.price_as_total(@reply)
    unproven.uniq.map { |amount| "o valor #{AiAgents::Guard::Money.format(amount)} não saiu de calculations: peça essa conta e escreva {{t1}}" }
  end

  def amounts(text)
    AiAgents::Guard::Money.scan(text).pluck(:amount)
  end

  def amounts_in(list, amount)
    list.any? { |other| AiAgents::Guard::Money.same?(other, amount) }
  end

  # The total of a calculation that was refused, written anyway.
  def states_refused?(text)
    refused = @quotes.values.reject(&:ok?).select { |quote| quote.problems.any?(&:misfit?) }.map { |quote| quote.total.round(2) } - proven
    amounts(text).intersect?(refused)
  end

  def written_amounts
    @written_amounts ||= @values.all.reject(&:percent?).map(&:amount) + amounts(@values.texts.join("\n")) + @case.offered
  end

  # Prices of the company written in the reply that are for other dates than the customer's, when
  # the right one is not there.
  def out_of_date(text)
    stated = amounts(text)
    (stated - proven).uniq.filter_map do |amount|
      same = @values.all.select { |value| value.price? && AiAgents::Guard::Money.same?(value.amount, amount) }
      same.first if same.any? && for_another_date?(same, stated)
    end
  end

  def for_another_date?(values, stated)
    right = values.filter_map { |value| @conditions.dated_rival(value)&.amount }
    values.all? { |value| @conditions.out_of_date?(value) } && !stated.intersect?(right)
  end
end
