# "Sem custo de deslocamento" is not about the free waiter, when the company itself writes that
# it does not charge for it.
class AiAgents::Guard::Exemptions
  HEADING = 60
  NAMED = /\bsem custo d[eoa]s? (\w{4,})/
  NOT_CHARGED = /\bnao (?:cobramos|e cobrad|ha (?:taxa|custo|cobranca)|tem (?:taxa|custo)|paga)/

  def initialize(sources)
    @sources = sources
  end

  # fact: AiAgents::CommercialFacts, something the company gives for free.
  def another?(fact, sentence)
    thing = AiAgents::TextMatch.normalize(sentence)[NAMED, 1]&.first(5)
    return false if thing.nil? || fact.stems.include?(thing)

    not_charged.any? { |written| AiAgents::TextMatch.stems(written).include?(thing) }
  end

  private

  # Each sentence with the short line above its paragraph: "Deslocamento: não cobramos...".
  def not_charged
    @not_charged ||= @sources.flat_map { |source| sentences(source.text.split(/\n{2,}/)) }
                             .select { |written| AiAgents::TextMatch.normalize(written).match?(NOT_CHARGED) }
  end

  def sentences(blocks)
    [nil, *blocks].each_cons(2).flat_map do |above, block|
      heading = above if above && above.length <= HEADING
      block.split(AiAgents::CommercialFacts::SENTENCE).map { |sentence| [heading, sentence].compact.join(': ') }
    end
  end
end
