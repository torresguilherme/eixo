# The calculations have to be of everything the customer counted, and of a product the customer
# or the reply tells apart from the others like it.
class AiAgents::Commerce::Checks::Asked
  Problem = AiAgents::Commerce::Conditions::Problem

  # last_reply: what the agent and the customer were already talking about.
  def initialize(values, kase, reply, last_reply: '')
    @before = AiAgents::TextMatch.stems(last_reply)
    @values = values
    @case = kase
    @reply = AiAgents::TextMatch.stems(reply)
  end

  # lines: of all the calculations of the answer.
  def problems(line, lines)
    [left_out(lines), which_one(line)].compact
  end

  private

  # "Sofá de 3 lugares e 4 cadeiras": a total of the sofa alone, with nothing about the chairs.
  def left_out(lines)
    covered = lines.flat_map { |line| line.stems + AiAgents::TextMatch.stems([line.price.about, *line.adjust.map(&:line)].join(' ')) }
    missing = @case.counts(@case.text).find { |number, word| number > 1 && sold?(word) && (covered + @reply).exclude?(word[0, 5]) }
    Problem.new(kind: :misfit, reason: "o cliente também pediu #{missing[0].to_i} #{missing[1]}") if missing
  end

  def sold?(word)
    word.present? && owners.any? { |owner| owner.first == word[0, 5] }
  end

  # "Quanto é a limpeza do sofá?", with one price for two seats and another for three.
  def which_one(line)
    own = line.price.owner
    return if own.empty? || line.price.source.nil? || told_by_measure?(line.price)

    told = AiAgents::TextMatch.stems(@case.said) + @reply + @before + numbers
    Problem.of(:unsure, 'produto', line.price) if others_like(line.price).any? { |other| same_to?(told, own, other) }
  end

  # Nothing that was said tells one from the other.
  def same_to?(told, own, other)
    mine, others = [own - other, other - own].map { |words| words & told }
    mine.empty? && (own.intersect?(told) || others.empty?)
  end

  # "Pequeno: até 10 kg" is told by the weight, not by the name.
  def told_by_measure?(price)
    [price.name, *Array(price.row).map(&:last)].compact.any? do |text|
      AiAgents::Commerce::AmountRange.in(AiAgents::TextMatch.normalize_keeping_marks(text))
    end
  end

  # Another product of the same kind of list, at another price.
  def others_like(price)
    same_list = @values.all.select { |value| value.price? && value.source.kind == price.source.kind && value.amount != price.amount }
    same_list.map(&:owner).uniq.select { |owner| owner.first == price.owner.first && (price.owner - owner).any? }
  end

  def numbers
    @case.numbers.map { |number| number.to_i.to_s }
  end

  def owners
    @owners ||= @values.all.select(&:price?).map(&:owner).compact_blank.uniq
  end
end
