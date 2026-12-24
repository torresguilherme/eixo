# Redoes the math of an amount the reply worked out from listed prices: a sum, a
# difference, "n x price", one table and six chairs with the delivery fee, or an
# instalment without interest. Only when the sentence says it is a calculation, and only
# from what is certain: the prices of the products named in the reply, quantities written
# by the customer or the reply, and fees verified in a company text.
class AiAgents::Guard::Arithmetic
  WORKED_OUT = Regexp.union(
    /diferenca|total|ao todo|\bou seja\b|somando|\bsomam?\b|\bjunt[oa]s?\b|\bconjunto\b|\btudo\b|\b(?:ficam?|saem) (?:em|por)\b|\bcustam\b/,
    /\bcorrespond\w+|\bequival\w+/,
    /\bmais\b.*\b(?:da|dao|ficam?|ficaria|sai)\b/, /\b\d{1,2} ?x\b|\bparcela\b|\bsinal\b|\bentrada\b/
  )
  # Just as good when the sentence also says how many ("6 cadeiras ficam R$ 1.920,00").
  MULTIPLIED = /\b(?:ficam?|ficariam?|da|dao|sa(?:i|em)|sera|serao)\b/
  COUNTED = /\b(?:[2-9]|[1-9]\d|dois|duas|tres|quatro|cinco|seis|sete|oito|nove|dez|quinze|vinte|trinta)\b/
  NUMBERS = AiAgents::Guard::Grounding::SPELLED
  MAX_ITEMS = 5

  # sentence: with the amounts written; "R$ 140,00 dos jogos + R$ 60,00 de entrega" is a sum.
  def self.stated?(sentence)
    return true if sentence.to_s.match?(/[+=]/)

    plain = AiAgents::TextMatch.normalize(sentence.to_s.gsub(AiAgents::Guard::Money::PATTERN, ' '))
    plain.match?(WORKED_OUT) || (plain.match?(MULTIPLIED) && plain.match?(COUNTED))
  end

  # said: what the customer wrote; fees: amounts verified in a company text.
  # declared: every amount the reply cited and the list or a text confirmed; earlier: totals
  # of the agent's last message that today's prices still give.
  def initialize(mentions:, reply:, said:, amounts:, source_text:)
    @mentions = mentions
    @reply = reply
    @said = said
    @fees = amounts[:fees].map(&:to_d).uniq
    @declared = amounts[:declared].map(&:to_d).uniq.first(MAX_ITEMS)
    @earlier = Array(amounts[:earlier])
    @source_text = source_text
  end

  # The amounts of the reply that today's prices give.
  def totals
    AiAgents::Guard::Money.scan(@reply).pluck(:amount).select { |found| results.any? { |amount| AiAgents::Guard::Money.same?(amount, found) } }
  end

  def redone?(found)
    *earlier, start = found[:before].split(AiAgents::Guard::Grounding::SENTENCE_END)
    rest = found[:after].split(AiAgents::Guard::Grounding::SENTENCE_END).first.to_s
    return true if adds_up?(found[:amount], "#{start}#{rest}")
    # "70 metros, certo? Fica R$ 203,00": how many may be in the sentence before.
    return false unless self.class.stated?("#{start}#{rest}") || self.class.stated?("#{earlier.last} #{start}#{rest}")

    results.any? { |amount| AiAgents::Guard::Money.same?(amount, found[:amount]) }
  end

  private

  # "R$ 128,00 no cartão (R$ 124,00 mais R$ 4,00)": the sentence shows what it added up.
  def adds_up?(amount, sentence)
    shown = AiAgents::Guard::Money.scan(sentence).pluck(:amount).uniq & (@declared + @fees + products.map { |source| source.price.to_d })
    sums_of(shown.first(MAX_ITEMS), from: 2).any? { |sum| AiAgents::Guard::Money.same?(sum, amount) }
  end

  def results
    @results ||= @earlier + worked + named_prices + baskets + sums_of(@declared, from: 2) + instalments + shares
  end

  # Pairs and multiples of the products the reply names.
  def named_prices
    prices = @mentions.all(@reply).map { |source, _| source.price.to_d }
    pairs = prices.combination(2).flat_map { |first, second| [first + second, (first - second).abs] }
    pairs + prices.product(quantities).map { |price, quantity| price * quantity }
  end

  # In steps, as a person would do it: each value with the increase or the discount the reply
  # gives, times how many, two of those together ("2 caixas e 5 avulsas"), plus the fees, and
  # the percentage of that ("20% das 6 parcelas").
  def worked
    units = (products.map { |source| source.price.to_d } + @declared + @fees).uniq.first(MAX_ITEMS + 3)
    changed = adjusted(units)
    totals = counted_out(units, changed)
    changed + totals + adjusted(totals) + parts_of(units + totals) + totals.product(@fees).map(&:sum)
  end

  def counted_out(units, changed)
    times = (units | changed).product(quantities).map { |unit, quantity| unit * quantity }
    times + (units | times).combination(2).map(&:sum)
  end

  def adjusted(amounts)
    amounts.product(factors).map { |amount, factor| (amount * factor).round(2) }
  end

  def parts_of(amounts)
    amounts.product(percents).map { |amount, percent| (amount * percent / 100).round(2) }
  end

  # Up or down as the reply says; whether the company wrote the percentage is checked apart.
  def factors
    plain = AiAgents::TextMatch.normalize(@reply)
    signs = [(1 if plain.match?(/\b(?:acresc|adicion|a mais)/)), (-1 if plain.match?(/\b(?:descont|abat|a menos)/))].compact
    percents.product(signs).map { |percent, sign| 1 + (sign * percent.to_d / 100) }
  end

  def percents
    written = @reply.scan(/(\d{1,2})\s?%/).flatten.map(&:to_i).uniq
    AiAgents::TextMatch.normalize(@reply).match?(/\bmetade\b/) ? written | [50] : written
  end

  # Every product at the quantity written next to its name, or alone when none is; with
  # the fee, when there is one.
  def baskets
    items = products.map { |source| source.price.to_d * (quantity_of(source) || line_quantity(source) || 1) }
    sums = sums_of(items, from: 1)
    # A bare list price is no calculation: it is checked against its product.
    (sums - products.map { |source| source.price.to_d }) + sums.product(@fees).map(&:sum)
  end

  def sums_of(items, from:)
    (from..items.size).flat_map { |size| items.combination(size).map(&:sum) }
  end

  def products
    @products ||= (@mentions.products(@reply) | @mentions.by_own_word(@reply)).first(MAX_ITEMS)
  end

  # The reply's own count, else the last one the customer gave.
  def quantity_of(source)
    noun = AiAgents::TextMatch.singular(AiAgents::TextMatch.normalize(source.name).split.first.to_s)
    [@reply, @said].each do |text|
      plain = AiAgents::TextMatch.normalize(text.gsub(AiAgents::Guard::Money::PATTERN, ' '))
      said = plain.scan(/\b(\d{1,3}|#{NUMBERS.keys.join('|')}) (\w+)/).select { |_, word| same_noun?(word, noun) }.map(&:first).last
      return NUMBERS[said] || said.to_i if said
    end
    nil
  end

  # "5 sessões" counts "Sessão de fisioterapia".
  def same_noun?(word, noun)
    AiAgents::TextMatch.singular(word)[0, 5] == noun[0, 5]
  end

  # "Os dois aparelhos saem por R$ 3.580,00": the count is in the amount of that product.
  def line_quantity(source)
    written = AiAgents::Guard::Money.scan(@reply).pluck(:amount)
    counted.find { |count| written.any? { |amount| AiAgents::Guard::Money.same?(source.price.to_d * count, amount) } }
  end

  # "2 aulas por semana em 4 semanas" are 8.
  def quantities
    counts = counted
    return counts unless AiAgents::TextMatch.normalize("#{@reply} #{@said}").match?(/\bpor (?:dia|semana|mes)\b/)

    counts | counts.combination(2).map { |first, second| first * second }
  end

  def counted
    text = "#{@reply} #{@said}".gsub(AiAgents::Guard::Money::PATTERN, ' ')
    text.scan(/\b\d{1,3}(?=\b|[a-z])/i).map(&:to_i).select { |number| number.between?(2, 100) }.uniq |
      AiAgents::TextMatch.tokens(text).filter_map { |word| NUMBERS[word] }.select { |number| number > 1 }
  end

  # "O sinal é de 30%: R$ 780,00". Guard::Grounding checks that the company wrote the percentage.
  def shares
    bases = (products.map { |source| source.price.to_d } + @declared + @earlier).uniq
    bases.product(percents).map { |price, percent| (price * percent / 100).round(2) }
  end

  # The company has to offer it without interest; how many is checked in Guard::Commitments.
  def instalments
    return [] unless AiAgents::TextMatch.normalize(@source_text).include?('sem juros')

    counts = @reply.scan(/\b(\d{1,2})\s?(?:x|vezes)\b/i).flatten.map(&:to_i).select(&:positive?)
    products.map { |source| source.price.to_d }.product(counts).map { |price, count| (price / count).round(2) }
  end
end
