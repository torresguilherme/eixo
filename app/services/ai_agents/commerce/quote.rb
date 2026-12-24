# One calculation asked by the model: { id:, lines: [{ item:, value:, quantity:, times:, adjust:, floor: }] }.
# The result only exists when every part of it was checked: see `problems`.
class AiAgents::Commerce::Quote
  MAX_LINES = 8
  # Subtotals of up to this many lines are worked out too ("os dois cardápios dão...").
  MAX_ADDED_UP = 5
  Problem = AiAgents::Commerce::Conditions::Problem

  attr_reader :id, :lines, :problems
  # recovered: found by EIXO behind a total the model wrote; pending: values the total still
  # depends on (AiAgents::Commerce::Completeness).
  # instead_of: what the model had asked for, when EIXO changed it (AiAgents::Commerce::Correction).
  attr_accessor :recovered, :pending, :instead_of

  def initialize(request, values:, kase:, conditions:, earlier: {})
    @id = request[:id]
    @lines = []
    @problems = []
    raise AiAgents::Commerce::LineReader::Invalid, 'número de linhas inválido' unless request[:lines].size.between?(1, MAX_LINES)

    reader = AiAgents::Commerce::LineReader.new(values, earlier)
    @lines = request[:lines].map { |line| reader.read(line) }
    @problems = check(values, kase, conditions)
  rescue AiAgents::Commerce::LineReader::Invalid => e
    @problems = [Problem.new(kind: :invalid, reason: e.message)]
  end

  def ok?
    @problems.empty?
  end

  def total
    @lines.sum(&:total)
  end

  # Without fees: what a minimum or a free delivery is counted on.
  def goods
    fee, goods = @lines.partition { |line| AiAgents::TextMatch.normalize(line.item).match?(AiAgents::Commerce::Charges::FEE) }
    (goods.presence || fee).sum(&:total)
  end

  # Something the company sells, and not a part of another total.
  def goods?
    @lines.any? { |line| line.price.source }
  end

  # Added by the system (AiAgents::Commerce::Completeness).
  def charge(value)
    @lines << AiAgents::Commerce::Line.of(value, added: true)
  end

  def increase(value)
    @lines.each { |line| line.adjust += [value] if line.price.source && !line.added }
  end

  def refuse(problems)
    @problems += problems
  end

  def values
    @lines.flat_map { |line| [line.price, *line.adjust, line.floor] }.compact.select(&:source).uniq
  end

  def complete?
    pending.blank?
  end

  # Amounts this calculation proves besides its total.
  def parts
    totals = @lines.map(&:total)
    totals + added_up(totals) + @lines.map(&:unit_total) + @lines.map(&:gross) + [@lines.sum(&:gross)]
  end

  private

  def added_up(totals)
    totals.size > MAX_ADDED_UP ? [] : (2..totals.size).flat_map { |size| totals.combination(size).map(&:sum) }
  end

  def check(values, kase, conditions)
    of_company = @lines.select { |line| line.price.source }
    cases = @lines.flat_map { |line| [line.price, *line.adjust].select(&:source).filter_map { |value| conditions.problem(value, line, @lines) } }
    cases + AiAgents::Commerce::Checks::Item.new(values, kase, conditions).problems(of_company) +
      AiAgents::Commerce::Checks::Count.new(values, kase, conditions.reply).problems(of_company) +
      AiAgents::Commerce::Checks::Duration.new(values, kase).problems(of_company) +
      AiAgents::Commerce::Checks::Discounts.new.problems(@lines) + check_amounts(values, kase, conditions.reply)
  end

  # What is taken off or paid in advance, and never added.
  def check_amounts(values, kase, reply)
    checks = [AiAgents::Commerce::Checks::Credit.new(values), AiAgents::Commerce::Checks::PerPerson.new(values),
              AiAgents::Commerce::Checks::Least.new(values, kase),
              AiAgents::Commerce::Checks::Deposit.new(values, kase, reply)]
    checks.flat_map { |check| check.problems(@lines) }
  end
end
