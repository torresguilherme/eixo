# The fee to take something, or somebody, to where the customer is: which one is for the city,
# and when it is free.
class AiAgents::Commerce::Freight
  WORDS = /\b(?:frete|entreg\w+|deslocamento|transporte|leva\w* e tra\w+|busca\w* e \w+|coleta)\b/
  # The company goes to the customer to do the work.
  TRAVEL = /\b(?:deslocamento|visita)\b/
  FREE = /\b(?:gratis|gratuit\w+|sem custo|cortesia|isent\w+)\b/
  # What is free "a partir de", "quando"... and does not say from how much in the same sentence.
  CONDITIONAL = /\b(?:quando|a partir|acima|se|caso|desde que)\b/
  FEE = /\btaxas?\b/
  # The fee itself, and not another one that goes with a delivery ("pedido entregue leva R$ 5 de embalagem").
  ITSELF = /\b(?:frete|entrega|deslocamento)\b/
  AT_THE_SHOP = /\b(?:retir\w+|busca\w*)\b/
  PICKUP = /\b(?:retir\w+|busco|vou buscar|pego (?:ai|la|na)|passo ai|levo ate|vou ate)\b/

  def initialize(kase, conditions, values)
    @values = values
    @case = kase
    @conditions = conditions
    @asked = AiAgents::TextMatch.normalize(kase.said)
  end

  # words: the ones of the value, its column and the title above it. As in AiAgents::Commerce::Charges#standing: certain only
  # for the city the customer named.
  def standing(value, quote, words:, each:)
    return unless concerns?(words) && owed?(value, quote)

    problem = @conditions.problem(value, AiAgents::Commerce::Line.of(value), quote.lines)
    return (:possible if problem.kind == :unsure) if problem

    here?(value) && !each ? :certain : :possible
  end

  # A line of the fee, for an order the company delivers for free.
  def needless(quote)
    quote.values.find { |value| value.price? && itself?(value) && here?(value) && free?(value, quote) }
  end

  # "Pedido mínimo" in the row of the city the order is taken to.
  def least_for(quote)
    fees = quote.values.select { |value| value.row && itself?(value) }
    fees.filter_map { |fee| in_the_row(fee, &:floor?) }.find { |least| least.amount > quote.goods }
  end

  private

  # Another column for the same city: from how much it is free, the least that is delivered.
  def in_the_row(value)
    @values.all.find { |other| yield(other) && other.row == value.row && other.source == value.source } if value.row
  end

  def owed?(value, quote)
    !taken?(value, quote) && !free?(value, quote)
  end

  # One delivery goes to one row of the table.
  def taken?(value, quote)
    value.row.present? && quote.values.any? { |other| other.row && other.source.title == value.source.title && itself?(other) }
  end

  def itself?(value)
    words = value.row ? [value.header, value.source.title] : [value.heading, value.clause]
    AiAgents::TextMatch.normalize(words.compact.join(' ')).match?(ITSELF)
  end

  def concerns?(words)
    !@asked.match?(PICKUP) && (@asked.match?(AiAgents::Commerce::Need::FREIGHT) || words.match?(TRAVEL))
  end

  def here?(value)
    @case.places.any? && @conditions.of_a_place?(value)
  end

  # "Grátis em Sorocaba a partir de R$ 250", and the goods cost that.
  def free?(value, quote)
    limit = in_the_row(value, &:limit?)
    return quote.goods >= limit.amount if limit

    offers.any? { |sentence| for_here?(sentence) && reached?(sentence, quote.goods) }
  end

  def offers
    sentences = @values.texts.flat_map { |text| text.split(/\n+/) }.flat_map { |paragraph| paragraph.split(/(?<=[.;!?])\s/) }
    sentences.select do |sentence|
      plain = AiAgents::TextMatch.normalize(sentence)
      plain.match?(FREE) && plain.match?(Regexp.union(WORDS, FEE)) && !plain.match?(AT_THE_SHOP)
    end
  end

  def reached?(sentence, goods)
    plain = AiAgents::TextMatch.normalize_keeping_marks(sentence)
    least = AiAgents::Commerce::AmountRange.in(plain)
    return !plain.match?(CONDITIONAL) if least.nil? || !least.money?

    least.cover?(goods)
  end

  def for_here?(sentence)
    places = @conditions.places_in(sentence)
    places.empty? || places.intersect?(@case.places)
  end
end
