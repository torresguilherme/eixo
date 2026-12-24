# Whether a value of the company is for the case of one line of a calculation. Every condition
# is read from the company's own words around the value; none is assumed.
#
# A condition the case contradicts is a misfit: the value is another one. A condition nobody
# can tell is unsure: the agent asks, or says for which case the value is. Neither lets the
# calculation through.
class AiAgents::Commerce::Conditions
  Problem = Struct.new(:kind, :reason, :written, keyword_init: true) do
    def self.of(kind, reason, value)
      new(kind: kind, reason: reason, written: value.row ? value.line : value.clause)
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
    @amounts.problem(value, line, lines) || @moments.problem(value, lines.map { |other| other.price.amount }) || @people.problem(value, line)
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

  # Another price of the company written for this very quantity.
  def rival(value, line, lines)
    subject = value.owner.presence || AiAgents::TextMatch.stems(line.item)
    return if subject.empty? || @amounts.ranges(value).any?

    others(value).find do |other|
      (subject - AiAgents::TextMatch.stems(other.about)).empty? && !of_other_goods?(other, value, lines) && @amounts.made_for?(other, line, lines)
    end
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

  # "Grama até 100 m²", beside "Só mudas, terra e adubo", for somebody buying a tree.
  def of_other_goods?(other, value, lines)
    return false unless other.row && other.row == value.row

    goods = lines.flat_map(&:stems)
    AiAgents::TextMatch.stems(value.header).intersect?(goods) && !AiAgents::TextMatch.stems(other.header).intersect?(goods)
  end

  def others(value)
    @values.all.select { |other| other.price? && !AiAgents::Guard::Money.same?(other.amount, value.amount) }
  end
end
