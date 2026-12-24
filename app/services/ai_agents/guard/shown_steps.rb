# Redoes a calculation step by step, as the reply shows it: "R$ 120,00 x 2 = R$ 240,00, a
# criança paga metade, R$ 60,00, mais R$ 18,00 de taxa: R$ 318,00". It starts from the amounts
# already proven (list, table, company text) and each amount it can redo becomes the base of
# the next one. One that no step gives stays unproven.
#
# Only the operations a person would do here: adding up, the difference of two, times a
# quantity somebody wrote, and a percentage the reply gives.
class AiAgents::Guard::ShownSteps
  MAX_PROVEN = 7
  MAX_QUANTITY = 10_000
  STEP = Regexp.union(/\b(?:ficam?|ficaria|da|dao|daria|sai|saem|soma\w*|total\w*|pag\w+|menos)\b/,
                      /\b(?:mais|metade|desconto|abat\w+|cai|fecha|corresponde\w*)\b/,
                      /\bou seja\b|\bao todo\b/)
  NUMBERS = AiAgents::Guard::Grounding::SPELLED

  # proven: amounts checked elsewhere; said: what the customer wrote.
  def initialize(reply:, said:, proven:)
    @reply = reply.to_s
    @text = "#{reply}\n#{said}"
    @proven = proven.map(&:to_d).uniq.first(MAX_PROVEN)
  end

  # pending: Money.scan entries of the reply. All of them have to come out of some step.
  def explain?(pending)
    left = pending.uniq { |found| found[:amount] }
    while left.any?
      done = left.select { |found| step?(found) && given?(found[:amount]) }
      return false if done.empty?

      @proven = (done.map { |found| found[:amount].to_d } + @proven).uniq.first(MAX_PROVEN)
      left -= done
    end
    true
  end

  private

  def step?(found)
    before = found[:before].split(AiAgents::Guard::Grounding::SENTENCE_END).last.to_s
    after = found[:after].split(AiAgents::Guard::Grounding::SENTENCE_END).first.to_s
    "#{before}#{after}".match?(/[+=−]/) || AiAgents::TextMatch.normalize("#{before} #{after}").match?(STEP)
  end

  def given?(amount)
    bases = @proven + sums + @proven.product(quantities).map { |price, count| price * count }
    results = (bases - @proven) + differences + bases.product(rates).map { |base, rate| (base * rate).round(2) }
    results.any? { |result| AiAgents::Guard::Money.same?(result, amount) }
  end

  def sums
    (2..@proven.size).flat_map { |size| @proven.combination(size).map(&:sum) }
  end

  # Only when the reply says something comes off: "R$ 2.100,00 mais R$ 50,00" is no R$ 2.050,00.
  def differences
    return [] unless @reply.match?(/−|\d - R\$/) || AiAgents::TextMatch.normalize(@reply).match?(/\b(?:menos|diferenca|abat\w+|descont\w+)\b/)

    @proven.combination(2).map { |first, second| (first - second).abs }
  end

  # 10% is a tenth of it, or what is left, or what it becomes, as the reply words it.
  def rates
    @rates ||= percents.flat_map { |percent| [percent / 100, *signs.map { |sign| 1 + (sign * percent / 100) }] }
  end

  def signs
    plain = AiAgents::TextMatch.normalize(@reply)
    [(1 if plain.match?(/\b(?:acresc|adicion|a mais)/)), (-1 if plain.match?(/\b(?:descont|abat|menos)/))].compact
  end

  def percents
    written = @reply.scan(/(\d{1,2}(?:,\d+)?)\s?%/).flatten.map { |value| value.tr(',', '.').to_d }
    AiAgents::TextMatch.normalize(@reply).match?(/\bmetade\b/) ? written | [50.to_d] : written
  end

  def quantities
    @quantities ||= begin
      plain = @text.gsub(AiAgents::Guard::Money::PATTERN, ' ').gsub(/\d+\s?%|\b\d{1,2}[:h]\d*/, ' ')
      digits = plain.scan(/(?<![\d.,])\d{1,5}(?![\d,])/).map(&:to_i)
      (digits | AiAgents::TextMatch.tokens(plain).filter_map { |word| NUMBERS[word] }).select { |number| number.between?(2, MAX_QUANTITY) }
    end
  end
end
