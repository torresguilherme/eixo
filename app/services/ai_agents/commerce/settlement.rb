# Works out the calculations of one answer and puts the results in its text. What comes out:
# the reply with the amounts written by EIXO, the amounts the reply may state (for the guard),
# and why something was not calculated (for the second draft).
class AiAgents::Commerce::Settlement
  # {{t1}}, {{t1.2}}, {{t1-t2}}, {{v12}}
  REFERENCE = /\{{1,2}\s*(t\d+(?:\.\d+)?(?:\s*-\s*t\d+)?|v\d+)\s*\}{1,2}/i
  WRITTEN = /(?:R\$\s*)?#{REFERENCE}/i
  # The code copied from the instructions, beside an amount already written: "R$ 7,00 {v12}".
  COPIED = /(?<=[\d%])\s*[({]{1,2}v\d+[)}]{1,2}/i

  # Whether a mark is left in the text, which no customer may read.
  def self.unfilled?(text)
    text.to_s.match?(REFERENCE)
  end

  attr_reader :quotes

  def initialize(requests, values:, kase:, reply:)
    @values = values
    @case = kase
    @reply = reply.to_s.gsub(COPIED, '')
    conditions = AiAgents::Commerce::Conditions.new(values: values, kase: kase, reply: @reply)
    @conditions = conditions
    @quotes = requests.each_with_object({}) do |request, done|
      done[request[:id]] = AiAgents::Commerce::Quote.new(request, values: values, kase: kase, conditions: conditions, earlier: done)
    end
  end

  # The text of the model with the results in it.
  def reply
    fill(@reply)
  end

  def fill(text)
    text.to_s.gsub(COPIED, '').gsub(WRITTEN) { |written| amount_of(Regexp.last_match(1).downcase.delete(' ')) || written }
  end

  def verified
    @quotes.values.select(&:ok?)
  end

  # Amounts EIXO worked out: totals, their parts, and the difference between two of them.
  def computed
    @computed ||= begin
      totals = verified.map(&:total)
      (totals + verified.flat_map(&:parts) + totals.combination(2).flat_map { |a, b| [(a - b).abs, a + b] }).uniq
    end
  end

  def values_used
    verified.flat_map(&:values).uniq
  end

  # [[:money, 7], [:percent, 10]]: already checked against the customer's case.
  def settled
    values_used.map(&:fact)
  end

  # Amounts the reply may state, or none when nothing was calculated.
  def proven
    computed + values_used.reject(&:percent?).map(&:amount)
  end

  def discounted?
    values_used.any? { |value| value.kind == :off }
  end

  def codes(text)
    [('calculation_refused' if states_refused?(text)), ('altered_total' if altered?(text)),
     ('wrong_context' if out_of_date(text).any?)].compact
  end

  # In words, for the model's second draft.
  def notes
    asked = @quotes.values.reject(&:ok?).flat_map do |quote|
      quote.problems.map do |problem|
        text = problem.kind == :unsure ? "falta saber (#{problem.reason}) para usar esse valor" : problem.reason
        "#{quote.id}: #{text}#{" — a empresa escreveu: #{problem.written.to_s.truncate(240).to_json}" if problem.written.present?}"
      end
    end
    (asked + out_of_date(@reply).map { |value| "o valor de #{value.line.truncate(240).to_json} não é o do período do cliente" }).uniq.first(4)
  end

  # What to ask the customer, when that is all that is missing.
  def missing
    problems = @quotes.values.flat_map(&:problems)
    problems.map(&:reason).uniq if problems.any? && problems.all? { |problem| problem.kind == :unsure }
  end

  private

  def amount_of(reference)
    return value_text(@values[reference]) if reference.start_with?('v')

    first, second = reference.split('-')
    left, right = [first, second].compact.map { |part| result(part) }
    return if left.nil? || (second && right.nil?)

    money(second ? (left - right).abs : left)
  end

  def result(reference)
    id, line = reference.split('.')
    quote = @quotes[id]
    return unless quote&.ok?
    return quote.total if line.nil?

    quote.lines[line.to_i - 1]&.total if line.to_i.positive?
  end

  def value_text(value)
    return if value.nil?

    value.percent? ? "#{(value.amount * 100).to_s('F').delete_suffix('.0').tr('.', ',')}%" : money(value.amount)
  end

  def money(amount)
    ActiveSupport::NumberHelper.number_to_currency(amount, unit: 'R$ ', separator: ',', delimiter: '.', precision: 2)
  end

  def amounts(text)
    AiAgents::Guard::Money.scan(text).pluck(:amount)
  end

  # The total of a calculation that was refused, written anyway.
  def states_refused?(text)
    refused = @quotes.values.reject(&:ok?).select { |quote| quote.problems.any?(&:misfit?) }.map { |quote| quote.total.round(2) } - proven
    amounts(text).intersect?(refused)
  end

  # Once EIXO worked it out, every amount is one of its results or one written somewhere.
  def altered?(text)
    return false if verified.empty?

    known = proven + written_amounts
    amounts(text).any? { |amount| known.none? { |other| AiAgents::Guard::Money.same?(amount, other) } }
  end

  def written_amounts
    @written_amounts ||= @values.all.reject(&:percent?).map(&:amount) + amounts(@values.texts.join("\n")) + @case.numbers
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
