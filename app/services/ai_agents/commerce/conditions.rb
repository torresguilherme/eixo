# Whether a value of the company is for the case of one line of a calculation. Every condition
# is read from the company's own words around the value; none is assumed.
#
# A condition the case contradicts is a misfit: the value is another one. A condition nobody
# can tell is unsure: the agent asks, or says for which case the value is. Neither lets the
# calculation through.
class AiAgents::Commerce::Conditions
  # fix: the only change that makes the line right, for AiAgents::Commerce::Correction.
  Problem = Struct.new(:kind, :reason, :written, :fix, keyword_init: true) do
    def self.of(kind, reason, value, **extra)
      new(kind: kind, reason: reason, written: value.row ? value.line : value.clause, **extra)
    end

    def misfit?
      kind == :misfit
    end
  end

  attr_reader :reply

  def initialize(values:, kase:, reply:)
    @values = values
    @reply = reply.to_s
    @amounts = Amounts.new(kase)
    @moments = Moments.new(kase, values: values, reply: @reply)
    @people = People.new(kase, values: values, reply: @reply)
  end

  # value: the price or a percentage of the line. nil when it is for this case.
  def problem(value, line, lines)
    of_amounts(value, line, lines) || @moments.problem(value, lines.map { |other| other.price.amount }) || @people.problem(value, line)
  end

  # Written for a date, a season or a day of the week.
  def dated?(value)
    @moments.dated?(value)
  end

  # A discount for a quantity, a period or a day that is the customer's.
  def dated_or_ranged?(value, line, lines)
    @amounts.reached?(value, line, lines) || (dated?(value) && @moments.made_for?(value))
  end

  def for_an_age?(value)
    @amounts.for_an_age?(value)
  end

  def of_a_place?(value)
    @people.of_a_place?(value)
  end

  def places_in(text)
    @people.places_in(text)
  end

  ADDED = /\b(?:taxas?|adiciona\w+|acrescim\w+|a mais|multa)\b/

  # Another price of the company written for this very quantity.
  def rival(value, line, lines)
    subject = value.owner.presence || AiAgents::TextMatch.stems(line.item)
    return if subject.empty? || @amounts.ranges(value).any?

    about = others(value).select { |other| (subject - AiAgents::TextMatch.stems(other.about)).empty? }
    about.find do |other|
      !of_something_else?(other, value, line, lines) && @amounts.made_for?(other, line, lines)
    end
  end

  # The row of the same table for what the customer measured: 30 kg is no "até 25 kg".
  def row_for_measure(value, line, lines)
    fitting = others(value).select do |other|
      other.row && other.header == value.header && other.source.title == value.source.title && @amounts.problem(other, line, lines).nil?
    end
    fitting.first if fitting.uniq(&:amount).one?
  end

  # Another column of the same row, for the season or the day the customer said.
  def dated_rival(value)
    others(value).find { |other| other.row == value.row && @moments.made_for?(other) } if value.row
  end

  # For a price written straight in the reply: only what a date or a day of the week settles.
  def out_of_date?(value)
    return false if @moments.told?(value)

    @moments.problem(value, AiAgents::Guard::Money.scan(@reply).pluck(:amount))&.misfit? || (!@moments.dated?(value) && dated_rival(value).present?)
  end

  private

  def of_amounts(value, line, lines)
    problem = @amounts.problem(value, line, lines)
    return problem unless problem&.misfit? && value.row
    return if same_elsewhere?(value, line, lines)

    measure = problem.reason == AiAgents::Commerce::Conditions::Amounts::MEASURE
    measure ? other_row(problem, row_for_measure(value, line, lines)) : other_column(problem, value, line, lines)
  end

  # The same price in the column of this quantity: "R$ 58 | R$ 58 | R$ 58".
  def same_elsewhere?(value, line, lines)
    @values.all.any? { |other| other.price? && other.row == value.row && other.amount == value.amount && @amounts.made_for?(other, line, lines) }
  end

  # The name of the row is in the text, so only the model can change it.
  def other_row(problem, right)
    problem.reason = "essa medida é de outra linha: o preço é o {#{right.code}} (#{right.subject})" if right
    problem
  end

  # "Até 39 pagantes" for 40: the price is in the next column of the same row.
  def other_column(problem, value, line, lines)
    right = others(value).select { |other| other.row == value.row && @amounts.made_for?(other, line, lines) }.uniq(&:amount)
    return problem unless right.one?

    problem.reason = "para esta quantidade o preço é o {#{right.first.code}}"
    problem.fix = { from: value.code, value: right.first.code }
    problem
  end

  # "Grama até 100 m²", beside "Só mudas, terra e adubo", for somebody buying a tree.
  def of_other_goods?(other, value, lines)
    return false unless other.row && other.row == value.row

    goods = lines.flat_map(&:stems)
    AiAgents::TextMatch.stems(value.header).intersect?(goods) && !AiAgents::TextMatch.stems(other.header).intersect?(goods)
  end

  def of_something_else?(other, value, line, lines)
    of_other_goods?(other, value, lines) || added_to?(other, line)
  end

  # "Com taxa de R$ 50 por estadia" goes with the price, and does not take its place.
  def added_to?(other, line)
    [other.clause, line.item].map { |text| AiAgents::TextMatch.normalize(text).match?(ADDED) } == [true, false]
  end

  def others(value)
    @values.all.select { |other| other.price? && !AiAgents::Guard::Money.same?(other.amount, value.amount) }
  end
end
