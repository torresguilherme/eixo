# One calculation asked by the model: { id:, lines: [{ item:, value:, quantity:, times:, adjust:, floor: }] }.
# The result only exists when every part of it was checked: see `problems`.
class AiAgents::Commerce::Quote
  MAX_LINES = 8
  # Subtotals of up to this many lines are worked out too ("os dois cardápios dão...").
  MAX_ADDED_UP = 5
  Problem = AiAgents::Commerce::Conditions::Problem

  attr_reader :id, :lines, :problems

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

  def values
    @lines.flat_map { |line| [line.price, *line.adjust, line.floor] }.compact.select(&:source).uniq
  end

  # Amounts this calculation proves besides its total.
  def parts
    totals = @lines.map(&:total)
    sums = totals.size > MAX_ADDED_UP ? [] : (2..totals.size).flat_map { |size| totals.combination(size).map(&:sum) }
    totals + sums + @lines.map(&:unit_total) + @lines.map(&:gross)
  end

  private

  def check(values, kase, conditions)
    of_company = @lines.select { |line| line.price.source }
    cases = @lines.flat_map { |line| [line.price, *line.adjust].select(&:source).filter_map { |value| conditions.problem(value, line, @lines) } }
    cases + AiAgents::Commerce::Checks::Item.new(values, kase, conditions).problems(of_company) +
      AiAgents::Commerce::Checks::Count.new(values, kase).problems(of_company) +
      AiAgents::Commerce::Checks::Duration.new(values, kase).problems(of_company) +
      AiAgents::Commerce::Checks::Discounts.new.problems(@lines)
  end
end
