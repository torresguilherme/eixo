# The fee to take something, or somebody, to where the customer is: which one is for the city,
# and when it is free.
class AiAgents::Commerce::Freight
  WORDS = /\b(?:frete|entreg\w+|deslocamento|transporte|leva\w* e tra\w+|busca\w* e \w+|coleta)\b/
  # The company goes to the customer to do the work.
  TRAVEL = /\b(?:deslocamento|visita)\b/
  FREE = /\b(?:gratis|gratuit\w+|sem custo|cortesia|isent\w+)\b/
  PICKUP = /\b(?:retir\w+|busco|vou buscar|pego (?:ai|la|na)|passo ai|levo ate|vou ate)\b/

  def initialize(kase, conditions)
    @case = kase
    @conditions = conditions
    @asked = AiAgents::TextMatch.normalize(kase.said)
  end

  # words: the ones of the value, its column and the title above it. As in AiAgents::Commerce::Charges#standing: certain only
  # for the city the customer named.
  def standing(value, quote, words:, each:)
    return unless concerns?(words) && !free?(value, quote)

    problem = @conditions.problem(value, AiAgents::Commerce::Line.of(value), quote.lines)
    return (:possible if problem.kind == :unsure) if problem

    here?(value) && !each ? :certain : :possible
  end

  private

  def concerns?(words)
    !@asked.match?(PICKUP) && (@asked.match?(AiAgents::Commerce::Need::FREIGHT) || words.match?(TRAVEL))
  end

  def here?(value)
    @case.places.any? && @conditions.of_a_place?(value)
  end

  # "Grátis em Sorocaba a partir de R$ 250", and the goods cost that.
  def free?(value, quote)
    offers(value.source).any? { |sentence| reached?(sentence, quote.goods) && for_here?(sentence) }
  end

  def offers(source)
    sentences = source.text.split(/\n+/).flat_map { |paragraph| paragraph.split(/(?<=[.;!?])\s/) }
    sentences.select { |sentence| AiAgents::TextMatch.normalize(sentence).then { |plain| plain.match?(FREE) && plain.match?(WORDS) } }
  end

  def reached?(sentence, goods)
    least = AiAgents::Commerce::AmountRange.in(AiAgents::TextMatch.normalize_keeping_marks(sentence))
    least.nil? || !least.money? || least.cover?(goods)
  end

  def for_here?(sentence)
    places = @conditions.places_in(sentence)
    places.empty? || places.intersect?(@case.places)
  end
end
