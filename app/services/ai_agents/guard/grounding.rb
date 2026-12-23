# Checks that times, durations and percentages in a reply come from the
# company's information (or repeat what the customer said, for times and
# durations), and that every amount of money is the price of the product it
# is written next to. An amount in a clause that names no product may also
# be a fee the model declared from a company text ("..., e a taxa de entrega
# é R$ 10,00"); a catalog price never passes that way, so "a torta custa,
# sim, R$ 65,00" still has to be the torta's price.
class AiAgents::Guard::Grounding
  TIME = /\b([01]?\d|2[0-3])(?:h([0-5]\d)?|:([0-5]\d))(?![\d%])/i
  DURATION = /\b(\d+)\s*(dias?|horas?|semanas?|meses|m[eê]s|minutos?|anos?)(\s+[úu]teis)?\b/i
  SPELLED = { 'um' => 1, 'uma' => 1, 'dois' => 2, 'duas' => 2, 'tres' => 3, 'quatro' => 4, 'cinco' => 5, 'seis' => 6, 'sete' => 7,
              'oito' => 8, 'nove' => 9, 'dez' => 10, 'quinze' => 15, 'vinte' => 20, 'trinta' => 30 }.freeze
  SPELLED_DURATION = /\b(?:em|ate|dentro de|de|por) (#{SPELLED.keys.join('|')}) (dia|hora|semana|mes|minuto|ano)(?:e?s)?\b/
  PERCENT = /(\d+(?:[.,]\d+)?)\s?%/
  PERCENT_WORDS = SPELLED.merge('quarenta' => 40, 'cinquenta' => 50, 'metade' => 50).freeze
  SPELLED_PERCENT = /\b(\d+|#{PERCENT_WORDS.keys.join('|')}) (?:por cento|do valor|do preco)\b/
  # A sum, difference or "n x price" the reply says it worked out.
  ARITHMETIC = /diferenca|total|ao todo|somando|\bsomam?\b|juntos|\b(?:ficam?|saem) (em|por)\b|\bcustam\b/

  def initialize(sources:, customer_text:, verified_amounts:, text_amounts: [])
    @sources = sources.values
    @source_text = @sources.map(&:text).join("\n")
    @customer_text = customer_text.to_s
    @verified_amounts = verified_amounts
    @text_amounts = text_amounts
  end

  def codes(reply)
    @reply = reply.to_s
    codes = []
    codes << 'unverified_amount' unless amounts_ok?(reply)
    codes << 'unverified_time' unless (times(reply) - times(@source_text) - times(@customer_text)).empty?
    codes << 'unverified_deadline' unless (durations(reply) - durations(@source_text) - durations(@customer_text)).empty?
    codes << 'unverified_discount' unless (percents(reply) - percents(@source_text)).empty?
    codes
  end

  private

  def amounts_ok?(reply)
    AiAgents::Guard::Money.scan(reply).all? { |found| amount_ok?(found) }
  end

  def amount_ok?(found)
    clause = found[:before].split(/[.!?\n,;]|\be\b/).last.to_s
    return true if last_mentioned(clause).nil? && declared?(@text_amounts, found[:amount])

    product = nearest_product(found[:before], found[:after])
    ok = product ? AiAgents::Guard::Money.same?(product.price, found[:amount]) : declared?(@verified_amounts, found[:amount])
    ok || computed?(found)
  end

  # Worked out from prices in the list, and the guard redoes the math: the
  # sum or difference of two products named in the reply, or a named
  # product times a quantity written by the customer or the reply. Only when
  # the sentence says it is a calculation.
  def computed?(found)
    sentence = found[:before].split(/(?<=[.!?\n])/).last.to_s + found[:after].split(/[.!?\n]/).first.to_s
    return false unless AiAgents::TextMatch.normalize(sentence).match?(ARITHMETIC)

    declared?(derived_amounts, found[:amount])
  end

  def derived_amounts
    @derived_amounts ||= begin
      prices = mentions.all(@reply).map { |source, _| source.price.to_d }
      pairs = prices.combination(2).flat_map { |first, second| [first + second, (first - second).abs] }
      pairs + prices.product(quantities).map { |price, quantity| price * quantity }
    end
  end

  def quantities
    "#{@reply} #{@customer_text}".gsub(AiAgents::Guard::Money::PATTERN, ' ').scan(/\b\d{1,3}\b/).map(&:to_i).select { |n| n.between?(2, 100) }.uniq |
      AiAgents::TextMatch.tokens("#{@reply} #{@customer_text}").filter_map { |word| SPELLED[word] }.select { |n| n > 1 }
  end

  def declared?(amounts, value)
    amounts.any? { |amount| AiAgents::Guard::Money.same?(amount, value) }
  end

  # The product named closest before the amount in its own sentence, else the
  # first one named right after it in that sentence ("R$ 65,00 é do bolo de
  # cenoura"), else the last one named in the previous sentence. Between names
  # that overlap ("bolo de chocolate" inside "bolo de chocolate com morango"),
  # the longer, more specific one wins.
  def nearest_product(before, after)
    sentences = before.split(/(?<=[.!?\n])/)
    last_mentioned(sentences.last.to_s) || first_mentioned(after.split(/[.!?\n]/).first.to_s) ||
      last_mentioned(sentences.last(2).join)
  end

  def last_mentioned(text)
    mentions.last(text)
  end

  def first_mentioned(text)
    mentions.first(text)
  end

  def mentions
    @mentions ||= AiAgents::Guard::Mentions.new(catalog)
  end

  def catalog
    @catalog ||= @sources.select { |source| source.kind == 'catalog' }
  end

  def times(text)
    text.to_s.scan(TIME).map { |hour, minutes_h, minutes_colon| format('%<h>02d:%<m>s', h: hour.to_i, m: minutes_h || minutes_colon || '00') }.uniq
  end

  def durations(text)
    digits = text.to_s.scan(DURATION).map { |number, unit, _| "#{number.to_i} #{singular(unit)}" }
    words = AiAgents::TextMatch.normalize(text).scan(SPELLED_DURATION).map { |number, unit| "#{SPELLED[number]} #{unit}" }
    digits | words
  end

  def singular(unit)
    plain = AiAgents::TextMatch.normalize(unit)
    plain == 'meses' ? 'mes' : plain.sub(/(?<!me)s\z/, '')
  end

  def percents(text)
    words = AiAgents::TextMatch.normalize(text).scan(SPELLED_PERCENT).flatten.map { |word| PERCENT_WORDS[word] || word }
    (text.to_s.scan(PERCENT).flatten.map { |value| value.tr(',', '.').to_d } + words.map(&:to_d)).uniq
  end
end
