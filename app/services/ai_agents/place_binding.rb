# Which place each value of a sentence belongs to, by the order things were written:
# "em Sorocaba sai R$ 60,00, ou R$ 85,00 em Votorantim" has the place before the first value
# and after the second. The closest name is not always the right one.
class AiAgents::PlaceBinding
  # groups: [[names, start, end]]; values: where each value starts, in order.
  def initialize(sentence, groups, values)
    @sentence = sentence
    @groups = groups
    @values = values
  end

  def of(position)
    bindings[position]&.first || []
  end

  private

  def bindings
    @bindings ||= @values.each_with_object({}) { |at, found| found[at] = choose(at, found.values) }
  end

  def choose(at, taken)
    before = @groups.reverse.find { |_, _, finish| finish <= at }
    after = @groups.find { |_, start, _| start > at && between(at, start).empty? }
    return after || before if before.nil? || after_another?(before, at, taken)

    before
  end

  # The place before already answers for an earlier value ("R$ 60,00 em Sorocaba e R$ 85,00...").
  def after_another?(before, at, taken)
    taken.include?(before) || between(before[2], at).any?
  end

  def between(start, finish)
    @values.select { |value| value > start && value < finish }
  end
end
