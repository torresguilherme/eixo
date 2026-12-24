# Two discounts the company does not add up, and one it gives only to the cheapest.
class AiAgents::Commerce::Checks::Discounts
  NOT_TOGETHER = /\bnao (?:se )?(?:som\w+|acumul\w+)|\bnao sao cumulativ\w+|\bvale so\b/
  CHEAPEST = /\b(?:mais barat|menor valor|menor preco)/

  def problems(lines)
    lines.flat_map { |line| [added_up(line), not_the_cheapest(line, lines)] }.compact
  end

  private

  def added_up(line)
    texts = line.discounts.map { |value| AiAgents::TextMatch.normalize(value.line) }
    refused('os dois descontos não se somam', line) if texts.many? && texts.any? { |text| text.match?(NOT_TOGETHER) }
  end

  def not_the_cheapest(line, lines)
    return unless line.discounts.any? { |value| AiAgents::TextMatch.normalize(value.clause).match?(CHEAPEST) }

    cheaper = lines.any? { |other| other.price.amount < line.price.amount && other.stems.intersect?(line.stems) }
    refused('o desconto é só no mais barato', line) if cheaper
  end

  def refused(reason, line)
    AiAgents::Commerce::Conditions::Problem.new(kind: :misfit, reason: reason, written: line.discounts.first.line)
  end
end
